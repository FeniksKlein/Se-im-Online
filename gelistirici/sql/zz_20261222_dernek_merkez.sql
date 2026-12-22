-- 22.12.2026 · DERNEK MERKEZİ — yönetim kurulu görevleri ve teklif, dernek/kurul sohbeti, yayınlar (bülten, rapor, ödül), aidat, vitrin,
-- toplantı, oylama, imza kampanyası, takip. Canlıda 21-22.12.2026 gecesi 6 migration'la kuruldu; kaynağı burada birleştirildi.
-- randevu_* bölümü: oyuncu işlevleri KAPALIDIR (oyunda gorusme_* kullanılır); randevu_muhatap ve randevu_muhataplar hedef seçicisi olarak kullanılır.
-- Hemen ardından zz_20261222_dernek_merkez_onarim.sql çalışmalı.

-- ---- canlı migration: randevu_20261222
create table if not exists oyun.randevu(
  id bigint generated always as identity primary key,
  talep_eden uuid not null,
  adina_tur text not null default 'kisi',
  adina_ref text not null,
  adina_ad text not null,
  muhatap_tur text not null,
  muhatap_ref text not null,
  muhatap_ad text not null,
  muhatap uuid,
  konu text not null,
  istek text not null,
  tarih timestamptz not null,
  sure_dk smallint not null default 30,
  acik boolean not null default false,
  durum text not null default 'bekliyor' check (durum in ('bekliyor','oneri','kabul','red','iptal','suresi_doldu','bitti')),
  oneri_tarih timestamptz,
  yanit_not text,
  yanitlayan uuid,
  yanit_at timestamptz,
  oda_bit timestamptz,
  uzatma smallint not null default 0,
  talep_geldi boolean not null default false,
  muhatap_geldi boolean not null default false,
  sonuc text check (sonuc in ('olumlu','degerlendirilecek','olumsuz')),
  sonuc_not text,
  sonuc_at timestamptz,
  hatirlatildi boolean not null default false,
  kaldirildi boolean not null default false,
  zaman timestamptz not null
);
create index if not exists randevu_talep_eden on oyun.randevu(talep_eden, zaman desc);
create index if not exists randevu_muhatap_kurum on oyun.randevu(muhatap_tur, muhatap_ref, zaman desc);
create index if not exists randevu_muhatap_kisi on oyun.randevu(muhatap, zaman desc) where muhatap is not null;
create index if not exists randevu_adina on oyun.randevu(adina_tur, adina_ref, zaman desc);
create index if not exists randevu_acik_is on oyun.randevu(tarih) where durum in ('bekliyor','oneri','kabul');
create index if not exists randevu_defter on oyun.randevu(zaman desc) where acik and not kaldirildi;
create table if not exists oyun.randevu_heyet(
  randevu_id bigint not null references oyun.randevu(id),
  user_id uuid not null,
  taraf text not null check (taraf in ('talep','muhatap')),
  ekleyen uuid,
  zaman timestamptz not null,
  primary key (randevu_id, user_id)
);
create index if not exists randevu_heyet_uye on oyun.randevu_heyet(user_id);
create table if not exists oyun.randevu_ayar(
  user_id uuid primary key,
  kisisel_kapali boolean not null default false,
  guncelleme timestamptz
);
alter table oyun.randevu enable row level security;
alter table oyun.randevu_heyet enable row level security;
alter table oyun.randevu_ayar enable row level security;
create or replace function oyun.dm_metin(m text, p_min int, p_max int, p_ad text) returns text
language plpgsql set search_path = '' as $$
declare s text := btrim(coalesce(m, ''));
begin
  if char_length(s) < p_min then raise exception '% en az % karakter olmalı.', p_ad, p_min; end if;
  if char_length(s) > p_max then raise exception '% en fazla % karakter olabilir (yazdığın: %).', p_ad, p_max, char_length(s); end if;
  s := oyun.metin_temizle(s, p_max);
  if oyun.baglanti_var(s) then raise exception 'Metinde bağlantı (link) paylaşmak yasaktır. Bağlantıyı kaldırıp yeniden dene.'; end if;
  return s;
end $$;
create or replace function oyun.randevu_muhatap(p_tur text, p_ref text, out ad text, out yetkili uuid, out kurumsal boolean)
language plpgsql stable set search_path = '' as $$
declare h oyun.profiller;
begin
  kurumsal := true;
  if p_tur = 'kisi' then
    kurumsal := false;
    if coalesce(p_ref, '') !~ '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' then return; end if;
    select * into h from oyun.profiller where id = p_ref::uuid and not yasakli;
    if h.id is not null then ad := coalesce(nullif(btrim(h.ad_soyad), ''), h.kad); yetkili := h.id; end if;
  elsif p_tur = 'parti' then
    if coalesce(p_ref, '') !~ '^[0-9]{1,12}$' then return; end if;
    select pa.ad, pa.gb into ad, yetkili from oyun.partiler pa where pa.id = p_ref::bigint and not pa.kapali;
  elsif p_tur in ('cb','tbmm','ym','bakanlik','valilik','belediye','oda','baro','dernek','sendika','gazete','tv') then
    select k.ad, k.yetkili into ad, yetkili from oyun.kurum_bilgi(p_tur, p_ref) k;
  end if;
end $$;
create or replace function oyun.randevu_muhatap_mi(r oyun.randevu, u uuid) returns boolean
language plpgsql stable set search_path = '' as $$
begin
  if u is null or r.id is null then return false; end if;
  if r.muhatap_tur = 'kisi' then return r.muhatap_ref = u::text; end if;
  if r.muhatap_tur = 'parti' then
    return exists (select 1 from oyun.partiler pa where pa.id = r.muhatap_ref::bigint and not pa.kapali
      and (pa.gb = u or exists (select 1 from oyun.parti_gby g where g.parti_id = pa.id and g.user_id = u
                                 and g.gorev in ('Dış İlişkilerden Sorumlu', 'Başkan Vekili'))));
  end if;
  if r.muhatap_tur = 'dernek' then return oyun.dernek_alan_yetki(r.muhatap_ref::bigint, u, 'protokol'); end if;
  return coalesce((select k.yetkili from oyun.kurum_bilgi(r.muhatap_tur, r.muhatap_ref) k) = u, false);
end $$;
create or replace function oyun.randevu_muhatapliklarim(u uuid) returns table(tur text, ref text)
language plpgsql stable set search_path = '' as $$
begin
  return query
    select 'kisi'::text, u::text
    union all select k.tur, k.ref from oyun.kurumlarim(u) k where k.tur <> 'dernek'
    union all select 'parti'::text, pa.id::text from oyun.partiler pa where not pa.kapali and (pa.gb = u
        or exists (select 1 from oyun.parti_gby g where g.parti_id = pa.id and g.user_id = u and g.gorev in ('Dış İlişkilerden Sorumlu', 'Başkan Vekili')))
    union all select 'dernek'::text, d.id::text from oyun.dernekler d where not d.kapali and d.baskan = u
    union all select 'dernek'::text, g.dernek_id::text from oyun.dernek_yk_gorev g
        join oyun.dernek_uyeler m on m.dernek_id = g.dernek_id and m.user_id = g.user_id and m.rol = 'yonetim'
        join oyun.dernekler d on d.id = g.dernek_id and not d.kapali
       where g.user_id = u and ('protokol' = any(oyun.dernek_gorev_alanlar(g.gorev)) or 'protokol' = any(g.ek_alan));
end $$;
create or replace function oyun.randevu_adina(u uuid) returns table(tur text, ref text, ad text)
language plpgsql stable set search_path = '' as $$
begin
  return query
    select 'kisi'::text, u::text, oyun.gorunen_ad(u)
    union all select x.tur, x.ref, (select k.ad from oyun.kurum_bilgi(x.tur, x.ref) k)
      from (select m.tur, m.ref from oyun.randevu_muhatapliklarim(u) m where m.tur not in ('kisi', 'parti')) x
    union all select 'parti'::text, pa.id::text, pa.ad from oyun.partiler pa where not pa.kapali
       and (pa.gb = u or exists (select 1 from oyun.parti_gby g where g.parti_id = pa.id and g.user_id = u));
end $$;
create or replace function oyun.randevu_taraf(r oyun.randevu, u uuid) returns text
language plpgsql stable set search_path = '' as $$
declare h text;
begin
  if u is null then return null; end if;
  if r.talep_eden = u then return 'talep'; end if;
  if r.muhatap = u and r.durum in ('kabul', 'bitti') then return 'muhatap'; end if;
  select x.taraf into h from oyun.randevu_heyet x where x.randevu_id = r.id and x.user_id = u;
  if h is not null then return 'heyet_' || h; end if;
  if oyun.randevu_muhatap_mi(r, u) then return 'muhatap'; end if;
  return null;
end $$;
create or replace function oyun.randevu_oda_uye(p_id bigint, u uuid) returns boolean
language plpgsql stable security definer set search_path = '' as $$
declare r oyun.randevu;
begin
  select * into r from oyun.randevu where id = p_id;
  if r.id is null or r.durum not in ('kabul', 'bitti') then return false; end if;
  return oyun.randevu_taraf(r, u) is not null;
end $$;
create or replace function oyun.randevu_oda_yazilir(p_id bigint) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from oyun.randevu r where r.id = p_id and r.durum = 'kabul'
                   and oyun.simdi() >= r.tarih - interval '5 minutes' and oyun.simdi() < r.oda_bit)
$$;
create or replace function oyun.randevu_json(r oyun.randevu, u uuid, t timestamptz) returns jsonb
language plpgsql stable set search_path = '' as $$
declare taraf text := oyun.randevu_taraf(r, u); ici boolean; m record;
begin
  ici := taraf is not null;
  if not ici and not (r.acik and not r.kaldirildi) then return null; end if;
  select * into m from oyun.randevu_muhatap(r.muhatap_tur, r.muhatap_ref);
  return jsonb_build_object(
    'id', r.id, 'taraf', taraf, 'acik', r.acik and not r.kaldirildi, 'durum', r.durum,
    'talep_eden', jsonb_build_object('kad', oyun.kad(r.talep_eden), 'ad', oyun.gorunen_ad(r.talep_eden)),
    'adina_tur', r.adina_tur, 'adina_ref', case when r.adina_tur = 'kisi' then null else r.adina_ref end, 'adina_ad', r.adina_ad,
    'muhatap_tur', r.muhatap_tur, 'muhatap_ref', case when r.muhatap_tur = 'kisi' then null else r.muhatap_ref end, 'muhatap_ad', r.muhatap_ad,
    'yetkili', case when coalesce(r.muhatap, m.yetkili) is not null then jsonb_build_object('kad', oyun.kad(coalesce(r.muhatap, m.yetkili)), 'ad', oyun.gorunen_ad(coalesce(r.muhatap, m.yetkili))) end,
    'konu', r.konu, 'istek', r.istek, 'tarih', r.tarih, 'sure_dk', r.sure_dk, 'zaman', r.zaman,
    'oneri_tarih', r.oneri_tarih, 'yanit_not', r.yanit_not, 'yanit_at', r.yanit_at,
    'oda_bit', r.oda_bit, 'uzatma', r.uzatma,
    'oda_acik', r.durum = 'kabul' and t >= r.tarih - interval '5 minutes' and t < r.oda_bit,
    'oda_kanal', case when ici and r.durum in ('kabul', 'bitti') then 'rv:' || r.id end,
    'talep_geldi', r.talep_geldi, 'muhatap_geldi', r.muhatap_geldi,
    'sonuc', r.sonuc, 'sonuc_not', r.sonuc_not, 'sonuc_at', r.sonuc_at,
    'yanitlayabilir', r.durum = 'bekliyor' and r.tarih > t and taraf = 'muhatap',
    'oneri_yanitlayabilir', r.durum = 'oneri' and r.oneri_tarih > t and taraf = 'talep',
    'sonuc_yazabilir', taraf = 'muhatap' and r.sonuc is null and ((r.durum = 'kabul' and t >= r.tarih) or r.durum = 'bitti'),
    'iptal_edebilir', taraf in ('talep', 'muhatap') and (r.durum in ('bekliyor', 'oneri') and taraf = 'talep' or r.durum = 'kabul' and t < r.tarih),
    'heyet', case when ici then coalesce((select jsonb_agg(jsonb_build_object('kad', oyun.kad(h.user_id), 'ad', oyun.gorunen_ad(h.user_id), 'taraf', h.taraf) order by h.zaman)
                    from oyun.randevu_heyet h where h.randevu_id = r.id), '[]'::jsonb) end);
end $$;
create or replace function public.randevu_iste(p_adina_tur text, p_adina_ref text, p_muh_tur text, p_muh_ref text,
  p_konu text, p_istek text, p_tarih timestamptz, p_sure int default 30, p_acik boolean default false) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); uy text; a record; m record; h oyun.profiller;
        ref text := btrim(coalesce(p_muh_ref, '')); atur text := coalesce(nullif(btrim(p_adina_tur), ''), 'kisi');
        konu text; istek text; yeni bigint; acik boolean; sure int := coalesce(p_sure, 30);
begin
  uy := oyun.uyari(p, t);
  if uy is not null then raise exception '%', uy; end if;
  perform pg_advisory_xact_lock(hashtext('randevu'), hashtext(p.id::text));
  select x.tur, x.ref, x.ad into a from oyun.randevu_adina(p.id) x
   where x.tur = atur and (atur = 'kisi' or x.ref = btrim(coalesce(p_adina_ref, ''))) limit 1;
  if a.tur is null then raise exception 'Bu kurum adına randevu isteme yetkin yok.'; end if;
  if p_muh_tur = 'kisi' then h := oyun.profil_bul(ref); ref := h.id::text; end if;
  select * into m from oyun.randevu_muhatap(p_muh_tur, ref);
  if m.ad is null then raise exception 'Randevu istenecek makam, kurum ya da oyuncu bulunamadı.'; end if;
  if m.yetkili is null then raise exception '% şu an boş; talebini yanıtlayacak bir yetkili yok.', m.ad; end if;
  if m.yetkili = p.id then raise exception 'Kendi makamından ya da kendinden randevu isteyemezsin.'; end if;
  if a.tur = p_muh_tur and a.ref = ref then raise exception 'Bir kurum kendisinden randevu isteyemez.'; end if;
  if p_muh_tur = 'kisi' then
    if oyun.engelli(m.yetkili, p.id) or oyun.engelli(p.id, m.yetkili) then raise exception 'Bu oyuncuya randevu talebi gönderilemiyor.'; end if;
    if exists (select 1 from oyun.randevu_ayar y where y.user_id = m.yetkili and y.kisisel_kapali) then
      raise exception '% kişisel randevu taleplerine kapalı. Makamı varsa makamından randevu isteyebilirsin.', m.ad;
    end if;
  end if;
  if sure not in (15, 30, 45, 60) then raise exception 'Görüşme süresi 15, 30, 45 ya da 60 dakika olabilir.'; end if;
  if p_tarih is null or p_tarih < t + interval '10 minutes' then raise exception 'Randevu en erken 10 dakika sonrasına istenebilir.'; end if;
  if p_tarih > t + interval '14 days' then raise exception 'Randevu en fazla 14 gün sonrasına istenebilir.'; end if;
  konu := oyun.dm_metin(p_konu, 5, 120, 'Konu');
  istek := oyun.dm_metin(p_istek, 20, 1500, 'Talep metni');
  if (select count(*) from oyun.randevu x where x.talep_eden = p.id and x.durum in ('bekliyor', 'oneri')) >= 5 then
    raise exception 'Yanıt bekleyen 5 randevu talebin var. Yeni talep için birinin sonuçlanmasını bekle ya da birini geri çek.';
  end if;
  if (select count(*) from oyun.randevu x where x.talep_eden = p.id and x.zaman > t - interval '24 hours') >= 8 then
    raise exception '24 saatte en çok 8 randevu talebi gönderebilirsin.';
  end if;
  if exists (select 1 from oyun.randevu x where x.talep_eden = p.id and x.muhatap_tur = p_muh_tur and x.muhatap_ref = ref
               and (x.durum in ('bekliyor', 'oneri') or (x.durum = 'kabul' and x.oda_bit > t))) then
    raise exception '% ile bekleyen ya da planlanmış bir randevun zaten var.', m.ad;
  end if;
  if exists (select 1 from oyun.randevu x where x.talep_eden = p.id and x.muhatap_tur = p_muh_tur and x.muhatap_ref = ref
               and x.durum = 'red' and x.yanit_at > t - interval '24 hours') then
    raise exception '% son talebini reddetti. Yeniden istemek için ret üzerinden 24 saat geçmeli.', m.ad;
  end if;
  if a.tur <> 'kisi' and (select count(*) from oyun.randevu x where x.adina_tur = a.tur and x.adina_ref = a.ref and x.zaman > t - interval '24 hours') >= 4 then
    raise exception '% adına 24 saatte en çok 4 randevu talebi gönderilebilir.', a.ad;
  end if;
  if (select count(*) from oyun.randevu x where x.muhatap_tur = p_muh_tur and x.muhatap_ref = ref and x.durum = 'bekliyor') >= 40 then
    raise exception '% için yanıt bekleyen çok sayıda talep var. Daha sonra yeniden dene.', m.ad;
  end if;
  acik := coalesce(p_acik, false) and m.kurumsal;
  insert into oyun.randevu(talep_eden, adina_tur, adina_ref, adina_ad, muhatap_tur, muhatap_ref, muhatap_ad, muhatap, konu, istek, tarih, sure_dk, acik, zaman)
    values (p.id, a.tur, a.ref, a.ad, p_muh_tur, ref, m.ad, m.yetkili, konu, istek, p_tarih, sure, acik, t) returning id into yeni;
  perform oyun.bildir(m.yetkili, format('%s%s senden randevu istiyor%s: “%s” · %s. Randevular ekranından yanıtla.',
    oyun.gorunen_ad(p.id), case when a.tur <> 'kisi' then format(' (%s adına)', a.ad) else '' end,
    case when m.kurumsal then format(' (%s)', m.ad) else '' end, konu,
    to_char(p_tarih at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')), t);
  if acik and a.tur <> 'kisi' then
    perform oyun.olay(case when a.tur = 'dernek' then 'dernek' else 'siyaset' end,
      format('%s, %s ile görüşmek için randevu istedi: “%s”.', a.ad, m.ad, konu), null, null, t);
  end if;
  return jsonb_build_object('tamam', true, 'id', yeni, 'acik', acik);
end $$;
create or replace function public.randevu_yanit(p_id bigint, p_karar text, p_not text default null, p_tarih timestamptz default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); r oyun.randevu; nt text := nullif(btrim(coalesce(p_not, '')), '');
begin
  select * into r from oyun.randevu where id = p_id for update;
  if r.id is null then raise exception 'Randevu talebi bulunamadı.'; end if;
  if not oyun.randevu_muhatap_mi(r, p.id) then raise exception 'Bu talebi yalnız % yetkilisi yanıtlayabilir.', r.muhatap_ad; end if;
  if r.durum <> 'bekliyor' then raise exception 'Bu talep daha önce yanıtlandı ya da geri çekildi.'; end if;
  if r.tarih <= t then raise exception 'İstenen saat geçti; talebin süresi doldu.'; end if;
  if nt is not null then nt := oyun.dm_metin(nt, 3, 400, 'Not'); end if;
  if p_karar = 'kabul' then
    if exists (select 1 from oyun.randevu x where x.id <> r.id and x.durum = 'kabul' and (x.muhatap = p.id or x.talep_eden = p.id)
                 and x.tarih < r.tarih + make_interval(mins => r.sure_dk) and x.oda_bit > r.tarih) then
      raise exception 'Bu saatte başka bir görüşmen var. Yeni bir saat önerebilirsin.';
    end if;
    update oyun.randevu set durum = 'kabul', muhatap = p.id, yanitlayan = p.id, yanit_at = t, yanit_not = nt,
           oda_bit = tarih + make_interval(mins => sure_dk) where id = r.id;
    perform oyun.bildir(r.talep_eden, format('%s randevu talebini kabul etti: “%s” · %s. Görüşme odası saatinden 5 dakika önce açılır (Randevular).',
      r.muhatap_ad, r.konu, to_char(r.tarih at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')), t);
  elsif p_karar = 'red' then
    if nt is null or char_length(nt) < 10 then raise exception 'Ret gerekçesi en az 10 karakter olmalı (talep eden görür).'; end if;
    update oyun.randevu set durum = 'red', yanitlayan = p.id, yanit_at = t, yanit_not = nt where id = r.id;
    perform oyun.bildir(r.talep_eden, format('%s randevu talebini kabul etmedi: “%s”. Gerekçe: %s', r.muhatap_ad, r.konu, nt), t);
    if r.acik and not r.kaldirildi and r.adina_tur <> 'kisi' then
      perform oyun.olay(case when r.adina_tur = 'dernek' then 'dernek' else 'siyaset' end,
        format('%s, %s tarafından istenen randevuyu kabul etmedi: “%s”.', r.muhatap_ad, r.adina_ad, r.konu), null, null, t);
    end if;
  elsif p_karar = 'oner' then
    if p_tarih is null or p_tarih < t + interval '10 minutes' then raise exception 'Önerdiğin saat en erken 10 dakika sonrası olabilir.'; end if;
    if p_tarih > t + interval '14 days' then raise exception 'Önerdiğin saat en fazla 14 gün sonrası olabilir.'; end if;
    update oyun.randevu set durum = 'oneri', oneri_tarih = p_tarih, yanitlayan = p.id, yanit_at = t, yanit_not = nt where id = r.id;
    perform oyun.bildir(r.talep_eden, format('%s randevun için yeni bir saat önerdi: %s (“%s”). Randevular ekranından kabul et ya da vazgeç.',
      r.muhatap_ad, to_char(p_tarih at time zone 'Europe/Istanbul', 'DD.MM HH24:MI'), r.konu), t);
  else
    raise exception 'Geçersiz karar.';
  end if;
  select * into r from oyun.randevu where id = p_id;
  return oyun.randevu_json(r, p.id, t);
end $$;
create or replace function public.randevu_oneri_yanit(p_id bigint, p_kabul boolean) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); r oyun.randevu;
begin
  select * into r from oyun.randevu where id = p_id and talep_eden = p.id for update;
  if r.id is null then raise exception 'Randevu talebi bulunamadı.'; end if;
  if r.durum <> 'oneri' then raise exception 'Yanıt bekleyen bir saat önerisi yok.'; end if;
  if coalesce(p_kabul, false) then
    if r.oneri_tarih <= t then raise exception 'Önerilen saat geçti. Yeni bir talep gönderebilirsin.'; end if;
    update oyun.randevu set durum = 'kabul', tarih = oneri_tarih, muhatap = yanitlayan,
           oda_bit = oneri_tarih + make_interval(mins => sure_dk) where id = r.id;
    if r.yanitlayan is not null then
      perform oyun.bildir(r.yanitlayan, format('%s önerdiğin saati kabul etti: “%s” · %s.', oyun.gorunen_ad(p.id), r.konu,
        to_char(r.oneri_tarih at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')), t);
    end if;
  else
    update oyun.randevu set durum = 'iptal', yanit_not = coalesce(yanit_not || ' · ', '') || 'Talep eden önerilen saati kabul etmedi.' where id = r.id;
    if r.yanitlayan is not null then
      perform oyun.bildir(r.yanitlayan, format('%s önerdiğin saati kabul etmedi; “%s” talebi kapandı.', oyun.gorunen_ad(p.id), r.konu), t);
    end if;
  end if;
  select * into r from oyun.randevu where id = p_id;
  return oyun.randevu_json(r, p.id, t);
end $$;
create or replace function public.randevu_iptal(p_id bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); r oyun.randevu; taraf text; diger uuid;
begin
  select * into r from oyun.randevu where id = p_id for update;
  if r.id is null then raise exception 'Randevu bulunamadı.'; end if;
  taraf := oyun.randevu_taraf(r, p.id);
  if taraf is null or taraf not in ('talep', 'muhatap') then raise exception 'Bu randevuyu yalnız iki taraftan biri iptal edebilir.'; end if;
  if r.durum in ('bekliyor', 'oneri') then
    if taraf <> 'talep' then raise exception 'Bekleyen talebi reddetmek için “Kabul etme” seçeneğini kullan.'; end if;
  elsif r.durum = 'kabul' then
    if r.tarih <= t then raise exception 'Görüşme başladı; artık iptal edilemez.'; end if;
  else
    raise exception 'Bu randevu zaten kapanmış.';
  end if;
  update oyun.randevu set durum = 'iptal', yanit_not = coalesce(yanit_not || ' · ', '') ||
         case when taraf = 'talep' then 'Talep eden geri çekti.' else 'Muhatap iptal etti.' end where id = r.id;
  diger := case when taraf = 'talep' then coalesce(r.muhatap, (select m.yetkili from oyun.randevu_muhatap(r.muhatap_tur, r.muhatap_ref) m)) else r.talep_eden end;
  if diger is not null and diger <> p.id then
    perform oyun.bildir(diger, format('“%s” konulu randevu iptal edildi (%s · %s).', r.konu, r.adina_ad, r.muhatap_ad), t);
  end if;
  insert into oyun.bildirimler(user_id, zaman, metin)
    select h.user_id, t, format('Heyetinde olduğun “%s” görüşmesi iptal edildi.', r.konu) from oyun.randevu_heyet h where h.randevu_id = r.id and h.user_id <> p.id;
  select * into r from oyun.randevu where id = p_id;
  return oyun.randevu_json(r, p.id, t);
end $$;
create or replace function public.randevu_heyet(p_id bigint, p_kad text, p_ekle boolean default true) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); r oyun.randevu; v_taraf text; h oyun.profiller;
begin
  select * into r from oyun.randevu where id = p_id for update;
  if r.id is null then raise exception 'Randevu bulunamadı.'; end if;
  v_taraf := oyun.randevu_taraf(r, p.id);
  if v_taraf is null or v_taraf not in ('talep', 'muhatap') then raise exception 'Heyeti yalnız görüşmenin iki tarafı belirler.'; end if;
  if r.durum not in ('bekliyor', 'oneri', 'kabul') or (r.oda_bit is not null and r.oda_bit <= t) then raise exception 'Bu randevu kapanmış; heyet değiştirilemez.'; end if;
  h := oyun.profil_bul(p_kad);
  if not coalesce(p_ekle, true) then
    delete from oyun.randevu_heyet x where x.randevu_id = r.id and x.user_id = h.id and x.taraf = v_taraf;
    if not found then raise exception 'Bu oyuncu senin heyetinde değil.'; end if;
  else
    if h.yasakli then raise exception 'Bu oyuncu heyete eklenemez.'; end if;
    if h.id in (r.talep_eden, coalesce(r.muhatap, r.talep_eden)) or oyun.randevu_taraf(r, h.id) is not null then raise exception 'Bu oyuncu zaten görüşmenin tarafı.'; end if;
    if oyun.engelli(h.id, p.id) then raise exception 'Bu oyuncu heyete eklenemiyor.'; end if;
    if (select count(*) from oyun.randevu_heyet x where x.randevu_id = r.id and x.taraf = v_taraf) >= 4 then raise exception 'Her taraf heyetine en çok 4 kişi alabilir.'; end if;
    insert into oyun.randevu_heyet(randevu_id, user_id, taraf, ekleyen, zaman) values (r.id, h.id, v_taraf, p.id, t);
    perform oyun.bildir(h.id, format('%s seni “%s” görüşmesinin heyetine ekledi (%s · %s, %s). Saatinde Randevular ekranından odaya girebilirsin.',
      oyun.gorunen_ad(p.id), r.konu, r.adina_ad, r.muhatap_ad, to_char(coalesce(case when r.durum = 'oneri' then r.oneri_tarih end, r.tarih) at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')), t);
  end if;
  return oyun.randevu_json(r, p.id, t);
end $$;
create or replace function public.randevu_oda(p_id bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); r oyun.randevu; taraf text;
begin
  select * into r from oyun.randevu where id = p_id for update;
  if r.id is null then raise exception 'Randevu bulunamadı.'; end if;
  taraf := oyun.randevu_taraf(r, p.id);
  if taraf is null then raise exception 'Bu görüşme odasına yalnız iki taraf ve heyetleri girebilir.'; end if;
  if r.durum not in ('kabul', 'bitti') then raise exception 'Bu randevu için görüşme odası açılmadı.'; end if;
  if r.durum = 'kabul' and t < r.tarih - interval '5 minutes' then
    raise exception 'Görüşme odası % saatinde açılır.', to_char((r.tarih - interval '5 minutes') at time zone 'Europe/Istanbul', 'DD.MM HH24:MI');
  end if;
  if r.durum = 'kabul' and t < r.oda_bit then
    if taraf in ('talep', 'heyet_talep') and not r.talep_geldi then update oyun.randevu set talep_geldi = true where id = r.id; end if;
    if taraf in ('muhatap', 'heyet_muhatap') and not r.muhatap_geldi then update oyun.randevu set muhatap_geldi = true where id = r.id; end if;
  end if;
  return jsonb_build_object('kanal', 'rv:' || r.id, 'acik', r.durum = 'kabul' and t < r.oda_bit, 'bit', r.oda_bit, 'baslik', r.konu);
end $$;
create or replace function public.randevu_uzat(p_id bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); r oyun.randevu; taraf text;
begin
  select * into r from oyun.randevu where id = p_id for update;
  if r.id is null then raise exception 'Randevu bulunamadı.'; end if;
  taraf := oyun.randevu_taraf(r, p.id);
  if taraf is null or taraf not in ('talep', 'muhatap') then raise exception 'Görüşmeyi yalnız iki taraftan biri uzatabilir.'; end if;
  if r.durum <> 'kabul' or t < r.tarih - interval '5 minutes' or t >= r.oda_bit then raise exception 'Görüşme odası şu an açık değil.'; end if;
  if r.uzatma >= 2 then raise exception 'Görüşme en çok 2 kez (toplam 30 dakika) uzatılabilir.'; end if;
  update oyun.randevu set oda_bit = oda_bit + interval '15 minutes', uzatma = uzatma + 1 where id = r.id;
  select * into r from oyun.randevu where id = p_id;
  return oyun.randevu_json(r, p.id, t);
end $$;
create or replace function public.randevu_sonuc(p_id bigint, p_sonuc text, p_not text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); r oyun.randevu; nt text := nullif(btrim(coalesce(p_not, '')), ''); sad text;
begin
  select * into r from oyun.randevu where id = p_id for update;
  if r.id is null then raise exception 'Randevu bulunamadı.'; end if;
  if not (r.muhatap = p.id or oyun.randevu_muhatap_mi(r, p.id)) then raise exception 'Sonucu yalnız % yetkilisi açıklayabilir.', r.muhatap_ad; end if;
  if not ((r.durum = 'kabul' and t >= r.tarih) or r.durum = 'bitti') then raise exception 'Sonuç, görüşme başladıktan sonra açıklanabilir.'; end if;
  if r.sonuc is not null then raise exception 'Bu görüşmenin sonucu zaten açıklandı.'; end if;
  if p_sonuc not in ('olumlu', 'degerlendirilecek', 'olumsuz') then raise exception 'Geçersiz sonuç.'; end if;
  if nt is not null then nt := oyun.dm_metin(nt, 3, 600, 'Açıklama'); end if;
  update oyun.randevu set sonuc = p_sonuc, sonuc_not = nt, sonuc_at = t where id = r.id;
  sad := case p_sonuc when 'olumlu' then 'olumlu karşıladı' when 'olumsuz' then 'kabul etmedi' else 'değerlendirmeye aldı' end;
  perform oyun.bildir(r.talep_eden, format('%s, “%s” konulu talebini %s.%s', r.muhatap_ad, r.konu, sad, case when nt is not null then ' Açıklama: ' || nt else '' end), t);
  if r.acik and not r.kaldirildi and r.adina_tur <> 'kisi' then
    perform oyun.olay(case when r.adina_tur = 'dernek' then 'dernek' else 'siyaset' end,
      format('%s, %s ile görüştü ve “%s” talebini %s.', r.muhatap_ad, r.adina_ad, r.konu, sad), null, null, t);
  end if;
  select * into r from oyun.randevu where id = p_id;
  return oyun.randevu_json(r, p.id, t);
end $$;
create or replace function public.randevu_merkez() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); gelen jsonb; giden jsonb; heyet jsonb;
begin
  select coalesce(jsonb_agg(oyun.randevu_json(r, p.id, t) order by (r.durum = 'bekliyor') desc, r.zaman desc), '[]'::jsonb) into gelen
    from (select x.* from oyun.randevu x join oyun.randevu_muhatapliklarim(p.id) k on k.tur = x.muhatap_tur and k.ref = x.muhatap_ref
           where x.talep_eden <> p.id and (x.durum in ('bekliyor', 'oneri') or x.zaman > t - interval '30 days')
           order by (x.durum = 'bekliyor') desc, x.zaman desc limit 60) r;
  select coalesce(jsonb_agg(oyun.randevu_json(r, p.id, t) order by r.zaman desc), '[]'::jsonb) into giden
    from (select x.* from oyun.randevu x where x.talep_eden = p.id order by x.zaman desc limit 40) r;
  select coalesce(jsonb_agg(oyun.randevu_json(r, p.id, t) order by r.tarih desc), '[]'::jsonb) into heyet
    from (select x.* from oyun.randevu x join oyun.randevu_heyet h on h.randevu_id = x.id and h.user_id = p.id
           where x.zaman > t - interval '30 days' order by x.tarih desc limit 20) r;
  return jsonb_build_object('simdi', t, 'gelen', gelen, 'giden', giden, 'heyet', heyet,
    'adina', (select coalesce(jsonb_agg(jsonb_build_object('tur', a.tur, 'ref', case when a.tur = 'kisi' then null else a.ref end, 'ad', a.ad)), '[]'::jsonb) from oyun.randevu_adina(p.id) a where a.ad is not null),
    'ayar', jsonb_build_object('kisisel_kapali', coalesce((select y.kisisel_kapali from oyun.randevu_ayar y where y.user_id = p.id), false)),
    'kurallar', jsonb_build_object('en_erken_dk', 10, 'en_gec_gun', 14, 'sureler', jsonb_build_array(15, 30, 45, 60), 'heyet', 4, 'bekleyen', 5));
end $$;
create or replace function public.randevu_ozet() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare u uuid := auth.uid(); t timestamptz := oyun.simdi();
begin
  if u is null then return '{}'::jsonb; end if;
  return jsonb_build_object(
    'bekleyen', (select count(*) from oyun.randevu x join oyun.randevu_muhatapliklarim(u) k on k.tur = x.muhatap_tur and k.ref = x.muhatap_ref
                  where x.durum = 'bekliyor' and x.tarih > t and x.talep_eden <> u),
    'oneri', (select count(*) from oyun.randevu x where x.talep_eden = u and x.durum = 'oneri' and x.oneri_tarih > t),
    'odalar', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'kanal', 'rv:' || x.id, 'konu', x.konu, 'adina_ad', x.adina_ad, 'muhatap_ad', x.muhatap_ad,
                         'tarih', x.tarih, 'oda_bit', x.oda_bit, 'acik', t >= x.tarih - interval '5 minutes' and t < x.oda_bit) order by x.tarih)
       from oyun.randevu x where x.durum = 'kabul' and x.oda_bit > t and x.tarih < t + interval '24 hours'
        and (x.talep_eden = u or x.muhatap = u or exists (select 1 from oyun.randevu_heyet h where h.randevu_id = x.id and h.user_id = u))), '[]'::jsonb));
end $$;
create or replace function public.randevu_detay(p_id bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); r oyun.randevu; j jsonb;
begin
  select * into r from oyun.randevu where id = p_id;
  j := oyun.randevu_json(r, p.id, t);
  if j is null then raise exception 'Randevu bulunamadı ya da görme yetkin yok.'; end if;
  return j;
end $$;
create or replace function public.randevu_muhataplar(p_grup text, p_ara text default null, p_il int default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare u uuid := auth.uid(); q text := btrim(coalesce(p_ara, '')); l jsonb := '[]'::jsonb; qq text;
begin
  if u is null then raise exception 'Giriş yapmalısın.'; end if;
  qq := '%' || replace(replace(replace(q, '\', '\\'), '%', '\%'), '_', '\_') || '%';
  if p_grup = 'devlet' then
    select coalesce(jsonb_agg(jsonb_build_object('tur', x.tur, 'ref', x.ref, 'ad', k.ad, 'yetkili', oyun.gorunen_ad(k.yetkili), 'yetkili_kad', oyun.kad(k.yetkili), 'bos', k.yetkili is null) order by x.sira), '[]'::jsonb) into l
      from (select 'cb'::text tur, '0'::text ref, 1 sira union all select 'tbmm', '0', 2 union all select 'ym', '0', 3
            union all select 'bakanlik', b.kod, 10 + row_number() over (order by b.ad) from oyun.bakanliklar b where b.aktif) x
      cross join lateral oyun.kurum_bilgi(x.tur, x.ref) k where k.ad is not null;
  elsif p_grup = 'il' then
    select coalesce(jsonb_agg(jsonb_build_object('tur', x.tur, 'ref', p_il::text, 'ad', k.ad, 'yetkili', oyun.gorunen_ad(k.yetkili), 'yetkili_kad', oyun.kad(k.yetkili), 'bos', k.yetkili is null) order by x.sira), '[]'::jsonb) into l
      from (values ('valilik', 1), ('belediye', 2), ('oda', 3)) x(tur, sira)
      cross join lateral oyun.kurum_bilgi(x.tur, p_il::text) k where k.ad is not null;
  elsif p_grup = 'parti' then
    select coalesce(jsonb_agg(jsonb_build_object('tur', 'parti', 'ref', pa.id::text, 'ad', pa.ad, 'yetkili', oyun.gorunen_ad(pa.gb), 'yetkili_kad', oyun.kad(pa.gb), 'bos', pa.gb is null) order by pa.uye desc, pa.ad), '[]'::jsonb) into l
      from (select x.id, x.ad, x.gb, (select count(*) from oyun.profiller pr where pr.parti_id = x.id) uye from oyun.partiler x
             where not x.kapali and (q = '' or x.ad ilike qq or x.kisa ilike qq) order by 4 desc limit 60) pa;
  elsif p_grup = 'dernek' then
    select coalesce(jsonb_agg(jsonb_build_object('tur', 'dernek', 'ref', d.id::text, 'ad', d.ad, 'yetkili', oyun.gorunen_ad(d.baskan), 'yetkili_kad', oyun.kad(d.baskan), 'bos', d.baskan is null) order by d.uye desc, d.ad), '[]'::jsonb) into l
      from (select x.id, x.ad, x.baskan, (select count(*) from oyun.dernek_uyeler m where m.dernek_id = x.id) uye from oyun.dernekler x
             where not x.kapali and (q = '' or x.ad ilike qq) order by 4 desc limit 40) d;
  elsif p_grup = 'kurum' then
    select coalesce(jsonb_agg(jsonb_build_object('tur', x.tur, 'ref', x.ref, 'ad', x.ad, 'yetkili', oyun.gorunen_ad(x.yetkili), 'yetkili_kad', oyun.kad(x.yetkili), 'bos', x.yetkili is null, 'tur_ad', x.tur_ad) order by x.tur, x.ad), '[]'::jsonb) into l
      from (select * from (
              select 'baro'::text tur, b.id::text ref, b.ad, b.baskan yetkili, 'Baro'::text tur_ad from oyun.baro b where q = '' or b.ad ilike qq
              union all select 'sendika', s.id::text, s.ad, s.baskan, 'Sendika' from oyun.sendika s where not s.kapali and (q = '' or s.ad ilike qq)
              union all select 'gazete', g.id::text, g.ad, g.sahip, 'Gazete' from oyun.oyuncu_gazeteleri g where g.aktif and (q = '' or g.ad ilike qq)
              union all select 'tv', k.id::text, k.ad, k.sahip, 'TV kanalı' from oyun.tv_kanal k where k.aktif and (q = '' or k.ad ilike qq)) z limit 60) x;
  elsif p_grup = 'kisi' then
    if char_length(q) < 2 then return '[]'::jsonb; end if;
    select coalesce(jsonb_agg(jsonb_build_object('tur', 'kisi', 'ref', pr.kad, 'ad', coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad), 'yetkili_kad', pr.kad, 'unvan', oyun.unvan(pr.id), 'bos', false) order by pr.son_gorulme desc nulls last), '[]'::jsonb) into l
      from (select x.* from oyun.profiller x where not x.yasakli and x.id <> u and (x.kad ilike qq or x.ad_soyad ilike qq)
             order by x.son_gorulme desc nulls last limit 20) pr;
  else
    raise exception 'Geçersiz rehber bölümü.';
  end if;
  return l;
end $$;
create or replace function public.randevu_defteri(p_tur text default null, p_ref text default null, p_limit int default 30) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare u uuid := auth.uid(); t timestamptz := oyun.simdi(); lim int := least(greatest(coalesce(p_limit, 30), 5), 60); l jsonb; k jsonb;
begin
  if u is null then raise exception 'Giriş yapmalısın.'; end if;
  select coalesce(jsonb_agg(oyun.randevu_json(r, u, t) order by r.zaman desc), '[]'::jsonb) into l
    from (select x.* from oyun.randevu x where x.acik and not x.kaldirildi
            and (p_tur is null or (x.muhatap_tur = p_tur and x.muhatap_ref = p_ref) or (x.adina_tur = p_tur and x.adina_ref = p_ref))
           order by x.zaman desc limit lim) r;
  if p_tur is not null then
    select jsonb_build_object('gelen', count(*), 'kabul', count(*) filter (where x.durum in ('kabul', 'bitti')),
        'red', count(*) filter (where x.durum = 'red'), 'yanitsiz', count(*) filter (where x.durum = 'suresi_doldu'),
        'bekleyen', count(*) filter (where x.durum = 'bekliyor'),
        'gelmedi', count(*) filter (where x.durum = 'bitti' and not x.muhatap_geldi),
        'olumlu', count(*) filter (where x.sonuc = 'olumlu'),
        'ort_yanit_saat', round((extract(epoch from avg(x.yanit_at - x.zaman) filter (where x.yanit_at is not null)) / 3600)::numeric, 1)) into k
      from oyun.randevu x where x.muhatap_tur = p_tur and x.muhatap_ref = p_ref and x.zaman > t - interval '30 days';
  end if;
  return jsonb_build_object('liste', l, 'karne', k);
end $$;
create or replace function public.randevu_ayar_kaydet(p_kisisel_kapali boolean) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi();
begin
  insert into oyun.randevu_ayar(user_id, kisisel_kapali, guncelleme) values (p.id, coalesce(p_kisisel_kapali, false), t)
    on conflict (user_id) do update set kisisel_kapali = excluded.kisisel_kapali, guncelleme = excluded.guncelleme;
  return jsonb_build_object('kisisel_kapali', coalesce(p_kisisel_kapali, false));
end $$;
create or replace function public.randevu_kaldir(p_id bigint, p_gerekce text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.yetki_zorunlu('sikayet'); t timestamptz := oyun.simdi(); r oyun.randevu; g text := btrim(coalesce(p_gerekce, ''));
begin
  if char_length(g) < 10 or char_length(g) > 300 then raise exception 'Gerekçe 10-300 karakter olmalı (talep eden görür).'; end if;
  select * into r from oyun.randevu where id = p_id for update;
  if r.id is null or r.kaldirildi or not r.acik then raise exception 'Kamuoyuna açık böyle bir randevu kaydı yok.'; end if;
  update oyun.randevu set kaldirildi = true where id = r.id;
  perform oyun.bildir(r.talep_eden, format('“%s” konulu randevu talebin Randevu Defteri''nden kaldırıldı. Sebep: %s İtiraz için Yönetime Yaz''ı kullan.', left(r.konu, 80), g), t);
  perform oyun.mod_log(p, 'icerik_kaldir', oyun.kad(r.talep_eden), format('randevu #%s · “%s” · %s', r.id, left(r.konu, 60), left(g, 120)));
  return jsonb_build_object('tamam', true);
end $$;
create or replace function oyun.randevu_tick() returns integer
language plpgsql security definer set search_path = '' as $$
declare t timestamptz := oyun.simdi(); r oyun.randevu; n int := 0; yet uuid;
begin
  if not pg_try_advisory_xact_lock(hashtext('oyun.randevu_tick')) then return 0; end if;
  for r in select * from oyun.randevu x where x.durum in ('bekliyor', 'oneri') and coalesce(case when x.durum = 'oneri' then x.oneri_tarih end, x.tarih) <= t
            order by x.tarih limit 50 for update skip locked loop
    update oyun.randevu set durum = 'suresi_doldu' where id = r.id;
    if r.durum = 'bekliyor' then
      perform oyun.bildir(r.talep_eden, format('%s, “%s” konulu randevu talebine istenen saate kadar yanıt vermedi; talep kapandı.', r.muhatap_ad, r.konu), t);
      if r.acik and not r.kaldirildi and r.adina_tur <> 'kisi' then
        perform oyun.olay(case when r.adina_tur = 'dernek' then 'dernek' else 'siyaset' end,
          format('%s, %s tarafından istenen randevuyu yanıtsız bıraktı: “%s”.', r.muhatap_ad, r.adina_ad, r.konu), null, null, t);
      end if;
    elsif r.yanitlayan is not null then
      perform oyun.bildir(r.yanitlayan, format('“%s” için önerdiğin saat yanıtsız kaldı; talep kapandı.', r.konu), t);
    end if;
    n := n + 1;
  end loop;
  for r in select * from oyun.randevu x where x.durum = 'kabul' and not x.hatirlatildi and x.tarih <= t + interval '10 minutes'
            order by x.tarih limit 50 for update skip locked loop
    update oyun.randevu set hatirlatildi = true where id = r.id;
    if r.oda_bit > t then
      insert into oyun.bildirimler(user_id, zaman, metin)
        select k.u, t, format('Görüşmen birazdan başlıyor: “%s” (%s · %s) %s. Randevular › Görüşme odasına gir.', r.konu, r.adina_ad, r.muhatap_ad,
                 to_char(r.tarih at time zone 'Europe/Istanbul', 'HH24:MI'))
          from (select r.talep_eden u union select r.muhatap union select h.user_id from oyun.randevu_heyet h where h.randevu_id = r.id) k where k.u is not null;
    end if;
    n := n + 1;
  end loop;
  for r in select * from oyun.randevu x where x.durum = 'kabul' and x.oda_bit <= t order by x.oda_bit limit 50 for update skip locked loop
    update oyun.randevu set durum = 'bitti' where id = r.id;
    yet := coalesce(r.muhatap, r.yanitlayan);
    if r.sonuc is null and yet is not null and r.muhatap_geldi then
      perform oyun.bildir(yet, format('“%s” görüşmesi sona erdi. Talep hakkındaki sonucu Randevular ekranından açıkla.', r.konu), t);
    end if;
    if not r.muhatap_geldi and r.talep_geldi then
      perform oyun.bildir(r.talep_eden, format('%s yetkilisi “%s” görüşmesine katılmadı.%s', r.muhatap_ad, r.konu,
        case when r.acik then ' Bu, Randevu Defteri''nde “muhatap gelmedi” olarak görünür.' else '' end), t);
    end if;
    n := n + 1;
  end loop;
  return n;
end $$;
do $izin$
declare r record;
begin
  for r in select p.oid::regprocedure::text imza, n.nspname, p.proname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
            where (n.nspname = 'oyun' and p.proname in ('dm_metin','randevu_muhatap','randevu_muhatap_mi','randevu_muhatapliklarim','randevu_adina','randevu_taraf',
                     'randevu_oda_uye','randevu_oda_yazilir','randevu_json','randevu_tick'))
               or (n.nspname = 'public' and p.proname in ('randevu_iste','randevu_yanit','randevu_oneri_yanit','randevu_iptal','randevu_heyet','randevu_oda','randevu_uzat',
                     'randevu_sonuc','randevu_merkez','randevu_ozet','randevu_detay','randevu_muhataplar','randevu_defteri','randevu_ayar_kaydet','randevu_kaldir')) loop
    execute format('revoke all on function %s from public, anon, authenticated', r.imza);
    if r.nspname = 'public' then execute format('grant execute on function %s to authenticated', r.imza); end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then execute format('grant execute on function %s to service_role', r.imza); end if;
  end loop;
end $izin$;

-- ---- canlı migration: dernek_merkez_1_kurul_sohbet_20261222
create or replace function oyun.dernek_gorev_alanlar(p_gorev text) returns text[]
language sql immutable set search_path = '' as $$
  select case p_gorev
    when 'baskan_yrd' then array['mali', 'yayin', 'protokol', 'toplanti', 'teskilat']
    when 'sekreter' then array['toplanti']
    when 'sayman' then array['mali']
    when 'basin' then array['yayin']
    when 'protokol' then array['protokol']
    when 'teskilat' then array['teskilat']
    else array[]::text[] end
$$;
create or replace function oyun.dernek_gorev_katalog() returns jsonb
language sql immutable set search_path = '' as $$
  select jsonb_build_array(
    jsonb_build_object('kod', 'baskan_yrd', 'ad', 'Başkan Yardımcısı', 'sinir', 2, 'alanlar', to_jsonb(oyun.dernek_gorev_alanlar('baskan_yrd')),
      'aciklama', 'Başkanın bütün yönetim işlerini yapabilir: aidat, yayın, imza kampanyası, toplantı, il başkanı atama.'),
    jsonb_build_object('kod', 'sekreter', 'ad', 'Genel Sekreter', 'sinir', 1, 'alanlar', to_jsonb(oyun.dernek_gorev_alanlar('sekreter')),
      'aciklama', 'Toplantı düzenler, üye oylaması açar, karar defterini tutar.'),
    jsonb_build_object('kod', 'sayman', 'ad', 'Sayman', 'sinir', 1, 'alanlar', to_jsonb(oyun.dernek_gorev_alanlar('sayman')),
      'aciklama', 'Haftalık aidatı belirler, tanıtım harcamasını yapar, mali özeti izler.'),
    jsonb_build_object('kod', 'basin', 'ad', 'Basın ve Yayın Sorumlusu', 'sinir', 1, 'alanlar', to_jsonb(oyun.dernek_gorev_alanlar('basin')),
      'aciklama', 'Bülten, rapor ve ödül yayımlar.'),
    jsonb_build_object('kod', 'protokol', 'ad', 'Dış İlişkiler ve Protokol Sorumlusu', 'sinir', 1, 'alanlar', to_jsonb(oyun.dernek_gorev_alanlar('protokol')),
      'aciklama', 'Makamlara imza kampanyası başlatır, gelen yanıtları izler; derneğin makamlarla ilişkilerini yürütür.'),
    jsonb_build_object('kod', 'teskilat', 'ad', 'Teşkilat Sorumlusu', 'sinir', 1, 'alanlar', to_jsonb(oyun.dernek_gorev_alanlar('teskilat')),
      'aciklama', 'Şubelerle ilgilenir; il başkanlarını atar ve görevden alır.'),
    jsonb_build_object('kod', 'faaliyet', 'ad', 'Sosyal Faaliyetler Sorumlusu', 'sinir', 1, 'alanlar', '[]'::jsonb,
      'aciklama', 'Etkinlik, kampanya ve projeleri yürütür (bu işler bütün kurula açıktır; sorumlusu bu kişidir).'),
    jsonb_build_object('kod', 'uye', 'ad', 'Yönetim Kurulu Üyesi', 'sinir', 99, 'alanlar', '[]'::jsonb,
      'aciklama', 'Dernek adına açıklama yapar, protesto düzenler, şube açar.'))
$$;
create or replace function oyun.dernek_gorev_ad(p_gorev text) returns text
language sql immutable set search_path = '' as $$
  select coalesce((select x->>'ad' from jsonb_array_elements(oyun.dernek_gorev_katalog()) x where x->>'kod' = p_gorev), 'Yönetim Kurulu Üyesi')
$$;
create or replace function oyun.dernek_gorev_sinir(p_gorev text) returns int
language sql immutable set search_path = '' as $$
  select (select (x->>'sinir')::int from jsonb_array_elements(oyun.dernek_gorev_katalog()) x where x->>'kod' = p_gorev)
$$;
create or replace function oyun.dernek_gorev_sira(p_gorev text) returns int
language sql immutable set search_path = '' as $$
  select coalesce(array_position(array['baskan_yrd', 'sekreter', 'sayman', 'basin', 'protokol', 'teskilat', 'faaliyet', 'uye'], p_gorev), 9)
$$;
create or replace function oyun.dernek_alan_ad2(p_alan text) returns text
language sql immutable set search_path = '' as $$
  select case p_alan when 'mali' then 'sayman' when 'yayin' then 'basın ve yayın sorumlusu' when 'protokol' then 'dış ilişkiler ve protokol sorumlusu'
    when 'toplanti' then 'genel sekreter' when 'teskilat' then 'teşkilat sorumlusu' else 'ilgili görevli' end
$$;
create table if not exists oyun.dernek_yk_gorev(
  dernek_id bigint not null references oyun.dernekler(id),
  user_id uuid not null,
  gorev text not null default 'uye',
  ek_alan text[] not null default '{}',
  atayan uuid,
  zaman timestamptz not null,
  primary key (dernek_id, user_id)
);
create index if not exists dernek_yk_gorev_uye on oyun.dernek_yk_gorev(user_id);
create table if not exists oyun.dernek_yk_teklif(
  id bigint generated always as identity primary key,
  dernek_id bigint not null references oyun.dernekler(id),
  hedef uuid not null,
  gorev text not null default 'uye',
  mesaj text,
  teklif_eden uuid not null,
  zaman timestamptz not null,
  son timestamptz not null,
  durum text not null default 'bekliyor' check (durum in ('bekliyor','kabul','red','geri','suresi_doldu')),
  yanit_at timestamptz
);
create unique index if not exists dernek_yk_teklif_tek on oyun.dernek_yk_teklif(dernek_id, hedef) where durum = 'bekliyor';
create index if not exists dernek_yk_teklif_hedef on oyun.dernek_yk_teklif(hedef) where durum = 'bekliyor';
create index if not exists dernek_yk_teklif_dernek on oyun.dernek_yk_teklif(dernek_id, zaman desc);
create or replace function oyun.dernek_alan_yetki(p_dernek bigint, u uuid, p_alan text) returns boolean
language sql stable set search_path = '' as $$
  select exists (select 1 from oyun.dernekler d where d.id = p_dernek and not d.kapali and d.baskan = u)
      or exists (select 1 from oyun.dernek_uyeler m
                   join oyun.dernekler d on d.id = m.dernek_id and not d.kapali
                   join oyun.dernek_yk_gorev g on g.dernek_id = m.dernek_id and g.user_id = m.user_id
                  where m.dernek_id = p_dernek and m.user_id = u and m.rol = 'yonetim'
                    and (p_alan = any(oyun.dernek_gorev_alanlar(g.gorev)) or p_alan = any(g.ek_alan)))
$$;
create or replace function oyun.dernek_alan_zorunlu(p_dernek bigint, u uuid, p_alan text) returns oyun.dernekler
language plpgsql stable set search_path = '' as $$
declare d oyun.dernekler;
begin
  select * into d from oyun.dernekler where id = p_dernek and not kapali;
  if d.id is null then raise exception 'Dernek bulunamadı.'; end if;
  if not oyun.dernek_alan_yetki(d.id, u, p_alan) then
    raise exception 'Bu işi derneğin başkanı, başkan yardımcısı ya da % yapabilir.', oyun.dernek_alan_ad2(p_alan);
  end if;
  return d;
end $$;
create or replace function oyun.dernek_yk_gorev_tg() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if tg_op = 'DELETE' then
    delete from oyun.dernek_yk_gorev g where g.dernek_id = old.dernek_id and g.user_id = old.user_id;
    update oyun.dernek_yk_teklif v set durum = 'geri', yanit_at = oyun.simdi() where v.dernek_id = old.dernek_id and v.teklif_eden = old.user_id and v.durum = 'bekliyor';
    return old;
  end if;
  if old.rol = 'yonetim' and new.rol is distinct from 'yonetim' then
    delete from oyun.dernek_yk_gorev g where g.dernek_id = new.dernek_id and g.user_id = new.user_id;
  end if;
  return new;
end $$;
drop trigger if exists dernek_yk_gorev_temizle on oyun.dernek_uyeler;
create trigger dernek_yk_gorev_temizle after update of rol or delete on oyun.dernek_uyeler
  for each row execute function oyun.dernek_yk_gorev_tg();
create or replace function oyun.dm_kanal_coz(u uuid, k text) returns text
language plpgsql stable security definer set search_path = '' as $$
declare v_tur text; n bigint;
begin
  if u is null or k is null or k !~ '^(dernek|dyk|rv):[0-9]{1,18}$' then return null; end if;
  v_tur := split_part(k, ':', 1); n := split_part(k, ':', 2)::bigint;
  if v_tur = 'dernek' then
    if exists (select 1 from oyun.dernek_uyeler m join oyun.dernekler d on d.id = m.dernek_id
                where m.dernek_id = n and m.user_id = u and not d.kapali) then return k; end if;
  elsif v_tur = 'dyk' then
    if exists (select 1 from oyun.dernek_uyeler m join oyun.dernekler d on d.id = m.dernek_id
                where m.dernek_id = n and m.user_id = u and m.rol in ('baskan', 'yonetim') and not d.kapali) then return k; end if;
  elsif oyun.randevu_oda_uye(n, u) then
    return k;
  end if;
  return null;
end $$;
create or replace function oyun.dm_kanal_baslik(k text) returns text
language plpgsql stable security definer set search_path = '' as $$
declare v_tur text := split_part(coalesce(k, ''), ':', 1); n bigint; v_ad text;
begin
  if k !~ '^(dernek|dyk|rv):[0-9]{1,18}$' then return null; end if;
  n := split_part(k, ':', 2)::bigint;
  if v_tur = 'rv' then
    select 'Görüşme · ' || r.adina_ad || ' – ' || r.muhatap_ad into v_ad from oyun.randevu r where r.id = n;
    return coalesce(v_ad, 'Görüşme odası');
  end if;
  select d.ad into v_ad from oyun.dernekler d where d.id = n;
  return coalesce(v_ad, 'Dernek') || case when v_tur = 'dyk' then ' · Yönetim Kurulu' else '' end;
end $$;
create or replace function oyun.dm_kanal_hata(k text) returns text
language sql immutable set search_path = '' as $$
  select case split_part(coalesce(k, ''), ':', 1)
    when 'dernek' then 'Dernek sohbetine yalnızca derneğin üyeleri girebilir.'
    when 'dyk' then 'Yönetim kurulu odasına yalnızca başkan ve yönetim kurulu üyeleri girebilir.'
    else 'Görüşme odasına yalnızca randevunun iki tarafı ve heyetleri girebilir.' end
$$;
create or replace function oyun.dm_kanal_yazabilir(k text) returns boolean
language sql stable security definer set search_path = '' as $$
  select case when k ~ '^rv:[0-9]{1,18}$' then oyun.randevu_oda_yazilir(split_part(k, ':', 2)::bigint) else true end
$$;
create or replace function oyun.dm_okunmamis(u uuid, k text, t timestamptz) returns integer
language sql stable set search_path = '' as $$
  select count(*)::int from (
    select 1 from oyun.mesajlar m
     where m.kanal = k and m.id > coalesce((select ko.son_id from oyun.kanal_okuma ko where ko.user_id = u and ko.kanal = k), 0)
       and m.user_id <> u and not m.gizli and m.zaman <= t and m.zaman + interval '0' > t - interval '3 days'
     order by m.id desc limit 99) z
$$;
do $yama$
declare v text;
begin
  -- kanal_* / mod_kanal_* yamaları zz_20261222_dernek_merkez_onarim.sql dosyasında (gorusme_kanal onları tam metinle yeniden yazar)
  select pg_get_functiondef(p.oid) into v from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'oyun' and p.proname = 'canli_sinyal_gorur';
  if v is not null and position('/*DM_KANAL*/' in v) = 0 then
    if position(' if p_anahtar ~ ''^sohbet:og:[0-9]{1,18}$'' then' in v) = 0 then raise exception 'canli_sinyal_gorur: çapa yok'; end if;
    v := replace(v, ' if p_anahtar ~ ''^sohbet:og:[0-9]{1,18}$'' then',
      ' /*DM_KANAL*/ if p_anahtar ~ ''^sohbet:(dernek|dyk|rv):[0-9]{1,18}$'' then return oyun.dm_kanal_coz(u, substr(p_anahtar, 8)) is not null; end if;' || E'\n' ||
      ' if p_anahtar ~ ''^sohbet:og:[0-9]{1,18}$'' then');
    execute v;
  end if;
  select pg_get_functiondef(p.oid) into v from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'oyun' and p.proname = 'sohbet_resmi_kanal';
  if v is not null and position('/*DM_KANAL*/' in v) = 0 then
    if position('  if k !~ ''^(il|belediye|parti|duyuru|yonetim|ittifak|og):[0-9]{1,9}$'' then return false; end if;' in v) = 0 then raise exception 'sohbet_resmi_kanal: çapa yok'; end if;
    v := replace(v, '  if k !~ ''^(il|belediye|parti|duyuru|yonetim|ittifak|og):[0-9]{1,9}$'' then return false; end if;',
      '  /*DM_KANAL*/ if k ~ ''^(dernek|dyk):[0-9]{1,9}$'' then return exists (select 1 from oyun.dernekler dd where dd.id = split_part(k, '':'', 2)::bigint and not dd.kapali); end if;' || E'\n' ||
      '  if k ~ ''^rv:[0-9]{1,9}$'' then return exists (select 1 from oyun.randevu rr where rr.id = split_part(k, '':'', 2)::bigint and rr.durum in (''kabul'', ''bitti'')); end if;' || E'\n' ||
      '  if k !~ ''^(il|belediye|parti|duyuru|yonetim|ittifak|og):[0-9]{1,9}$'' then return false; end if;');
    execute v;
  end if;
  select pg_get_functiondef(p.oid) into v from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'oyun' and p.proname = 'sohbet_sabit_kanal';
  if v is not null and position('''dernek''' in v) = 0 then
    if position('in (''parti'', ''yonetim'', ''og'')' in v) = 0 then raise exception 'sohbet_sabit_kanal: çapa yok'; end if;
    v := replace(v, 'in (''parti'', ''yonetim'', ''og'')', 'in (''parti'', ''yonetim'', ''og'', ''dernek'', ''dyk'')');
    execute v;
  end if;
  select pg_get_functiondef(p.oid) into v from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'oyun' and p.proname = 'sohbet_sabit_yetki';
  if v is not null and position('/*DM_KANAL*/' in v) = 0 then
    if position('  if tur = ''og'' then' in v) = 0 then raise exception 'sohbet_sabit_yetki: çapa yok'; end if;
    v := replace(v, '  if tur = ''og'' then',
      '  /*DM_KANAL*/ if tur in (''dernek'', ''dyk'') then' || E'\n' ||
      '    return exists (select 1 from oyun.dernek_uyeler dm join oyun.dernekler dd on dd.id = dm.dernek_id where dm.dernek_id = kid and dm.user_id = p.id and dm.rol in (''baskan'', ''yonetim'') and not dd.kapali);' || E'\n' ||
      '  end if;' || E'\n' || '  if tur = ''og'' then');
    execute v;
  end if;
  select pg_get_functiondef(p.oid) into v from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'dernek_il_baskani_ata';
  if v is not null and position('dernek_alan_yetki' in v) = 0 then
    if position('if d.id is null or d.baskan is distinct from p.id then raise exception ''İl başkanını yalnız derneğin başkanı belirler.''; end if;' in v) = 0 then raise exception 'dernek_il_baskani_ata: çapa yok'; end if;
    v := replace(v, 'if d.id is null or d.baskan is distinct from p.id then raise exception ''İl başkanını yalnız derneğin başkanı belirler.''; end if;',
      'if d.id is null or not oyun.dernek_alan_yetki(d.id, p.id, ''teskilat'') then raise exception ''İl başkanını derneğin başkanı, başkan yardımcısı ya da teşkilat sorumlusu belirler.''; end if;');
    execute v;
  end if;
end $yama$;

-- ---- canlı migration: dernek_merkez_2_tablolar_kurul_20261222
create table if not exists oyun.dernek_yayin(
  id bigint generated always as identity primary key,
  dernek_id bigint not null references oyun.dernekler(id),
  tur text not null check (tur in ('bulten','rapor','odul')),
  baslik text not null,
  metin text not null,
  hedef_tur text,
  hedef_ref text,
  hedef_ad text,
  puan smallint check (puan between 1 and 10),
  yazan uuid,
  zaman timestamptz not null,
  okunma integer not null default 0,
  alkis integer not null default 0,
  kaldirildi boolean not null default false
);
create index if not exists dernek_yayin_dernek on oyun.dernek_yayin(dernek_id, zaman desc);
create index if not exists dernek_yayin_zaman on oyun.dernek_yayin(zaman desc) where not kaldirildi;
create table if not exists oyun.dernek_yayin_iz(
  yayin_id bigint not null references oyun.dernek_yayin(id),
  user_id uuid not null,
  alkis boolean not null default false,
  zaman timestamptz not null,
  primary key (yayin_id, user_id)
);
create table if not exists oyun.dernek_takip(
  dernek_id bigint not null references oyun.dernekler(id),
  user_id uuid not null,
  zaman timestamptz not null,
  primary key (dernek_id, user_id)
);
create index if not exists dernek_takip_uye on oyun.dernek_takip(user_id);
create or replace function oyun.dernek_yayin_json(y oyun.dernek_yayin, u uuid, p_tam boolean) returns jsonb
language sql stable set search_path = '' as $$
  select jsonb_build_object('id', y.id, 'dernek', oyun.dernek_json(y.dernek_id), 'tur', y.tur, 'baslik', y.baslik,
    'metin', case when p_tam then y.metin else left(y.metin, 220) end, 'uzun', char_length(y.metin) > 220,
    'hedef_tur', y.hedef_tur, 'hedef_ad', y.hedef_ad, 'puan', y.puan, 'yazan', oyun.gorunen_ad(y.yazan), 'zaman', y.zaman,
    'okunma', y.okunma, 'alkis', y.alkis,
    'alkisladim', exists (select 1 from oyun.dernek_yayin_iz i where i.yayin_id = y.id and i.user_id = u and i.alkis))
$$;
create table if not exists oyun.dernek_ekonomi(
  dernek_id bigint primary key references oyun.dernekler(id),
  aidat numeric not null default 0 check (aidat >= 0 and aidat <= 5000),
  aidat_at timestamptz
);
create table if not exists oyun.dernek_aidat(
  dernek_id bigint not null references oyun.dernekler(id),
  user_id uuid not null,
  hafta date not null,
  tutar numeric not null,
  zaman timestamptz not null,
  primary key (dernek_id, user_id, hafta)
);
create index if not exists dernek_aidat_hafta on oyun.dernek_aidat(dernek_id, hafta);
create table if not exists oyun.dernek_vitrin(
  id bigint generated always as identity primary key,
  dernek_id bigint not null references oyun.dernekler(id),
  yuva smallint not null,
  bas timestamptz not null,
  bit timestamptz not null,
  bedel numeric not null,
  slogan text not null,
  acan uuid,
  zaman timestamptz not null
);
create index if not exists dernek_vitrin_bit on oyun.dernek_vitrin(bit);
create or replace function oyun.dernek_vitrin_fiyat() returns jsonb
language sql stable set search_path = '' as $$
  select jsonb_build_object('1', round(15000 * e / 500) * 500, '3', round(40000 * e / 500) * 500, '7', round(85000 * e / 500) * 500, 'yuva', 5)
  from (select coalesce((select endeks from oyun.ulke where id = 1), 1) e) z
$$;
create table if not exists oyun.dernek_toplanti(
  id bigint generated always as identity primary key,
  dernek_id bigint not null references oyun.dernekler(id),
  tur text not null check (tur in ('uye','yk')),
  baslik text not null,
  gundem text,
  bas timestamptz not null,
  bit timestamptz not null,
  acan uuid,
  zaman timestamptz not null,
  iptal boolean not null default false,
  duyuruldu boolean not null default false
);
create index if not exists dernek_toplanti_dernek on oyun.dernek_toplanti(dernek_id, bas desc);
create index if not exists dernek_toplanti_bekleyen on oyun.dernek_toplanti(bas) where not duyuruldu and not iptal;
create table if not exists oyun.dernek_toplanti_yoklama(
  toplanti_id bigint not null references oyun.dernek_toplanti(id),
  user_id uuid not null,
  zaman timestamptz not null,
  primary key (toplanti_id, user_id)
);
create table if not exists oyun.dernek_oylama(
  id bigint generated always as identity primary key,
  dernek_id bigint not null references oyun.dernekler(id),
  kapsam text not null check (kapsam in ('uye','yk')),
  soru text not null,
  secenekler text[] not null,
  bit timestamptz not null,
  acan uuid,
  zaman timestamptz not null,
  kaldirildi boolean not null default false
);
create index if not exists dernek_oylama_dernek on oyun.dernek_oylama(dernek_id, zaman desc);
create table if not exists oyun.dernek_oylama_oy(
  oylama_id bigint not null references oyun.dernek_oylama(id),
  user_id uuid not null,
  secenek smallint not null,
  zaman timestamptz not null,
  primary key (oylama_id, user_id)
);
create table if not exists oyun.dernek_imza_kampanya(
  id bigint generated always as identity primary key,
  dernek_id bigint not null references oyun.dernekler(id),
  baslik text not null,
  metin text not null,
  muhatap_tur text not null,
  muhatap_ref text not null,
  muhatap_ad text not null,
  hedef integer not null,
  imza integer not null default 0,
  bit timestamptz not null,
  acan uuid,
  zaman timestamptz not null,
  durum text not null default 'acik' check (durum in ('acik','teslim','yanitlandi','suresi_doldu','kaldirildi')),
  teslim_at timestamptz,
  yanit text,
  yanit_sonuc text check (yanit_sonuc in ('olumlu','degerlendirilecek','olumsuz')),
  yanitlayan uuid,
  yanit_at timestamptz
);
create index if not exists dernek_imza_kampanya_dernek on oyun.dernek_imza_kampanya(dernek_id, zaman desc);
create index if not exists dernek_imza_kampanya_acik on oyun.dernek_imza_kampanya(bit) where durum = 'acik';
create index if not exists dernek_imza_kampanya_muhatap on oyun.dernek_imza_kampanya(muhatap_tur, muhatap_ref) where durum = 'teslim';
create table if not exists oyun.dernek_imza(
  kampanya_id bigint not null references oyun.dernek_imza_kampanya(id),
  user_id uuid not null,
  zaman timestamptz not null,
  primary key (kampanya_id, user_id)
);
create index if not exists dernek_imza_uye on oyun.dernek_imza(user_id);
do $rls$
declare x text;
begin
  foreach x in array array['dernek_yk_gorev','dernek_yk_teklif','dernek_yayin','dernek_yayin_iz','dernek_takip','dernek_ekonomi','dernek_aidat','dernek_vitrin',
                           'dernek_toplanti','dernek_toplanti_yoklama','dernek_oylama','dernek_oylama_oy','dernek_imza_kampanya','dernek_imza'] loop
    execute format('alter table oyun.%I enable row level security', x);
  end loop;
end $rls$;
create or replace function oyun.dernek_imza_json(k oyun.dernek_imza_kampanya, u uuid, t timestamptz) returns jsonb
language sql stable set search_path = '' as $$
  select jsonb_build_object('id', k.id, 'dernek', oyun.dernek_json(k.dernek_id), 'baslik', k.baslik, 'metin', k.metin,
    'muhatap_tur', k.muhatap_tur, 'muhatap_ad', k.muhatap_ad, 'hedef', k.hedef, 'imza', k.imza, 'bit', k.bit, 'zaman', k.zaman,
    'durum', case when k.durum = 'acik' and k.bit <= t then 'suresi_doldu' else k.durum end, 'teslim_at', k.teslim_at,
    'yanit', k.yanit, 'yanit_sonuc', k.yanit_sonuc, 'yanit_at', k.yanit_at, 'yanitlayan', oyun.gorunen_ad(k.yanitlayan),
    'imzaladim', exists (select 1 from oyun.dernek_imza i where i.kampanya_id = k.id and i.user_id = u),
    'yanitlayabilir', k.durum = 'teslim' and coalesce((select m.yetkili from oyun.randevu_muhatap(k.muhatap_tur, k.muhatap_ref) m) = u, false))
$$;
create or replace function public.dernek_merkez(p_dernek bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); t timestamptz := oyun.simdi(); d oyun.dernekler; v_rol text; yk boolean; uye boolean; h date;
        eko oyun.dernek_ekonomi; v_alan jsonb;
begin
  if u is null then raise exception 'Giriş yapmalısın.'; end if;
  select * into d from oyun.dernekler where id = p_dernek;
  if d.id is null then raise exception 'Dernek bulunamadı.'; end if;
  h := oyun.arena_hafta(t);
  select m.rol into v_rol from oyun.dernek_uyeler m where m.dernek_id = d.id and m.user_id = u;
  uye := v_rol is not null; yk := coalesce(v_rol in ('baskan', 'yonetim'), false);
  select * into eko from oyun.dernek_ekonomi e where e.dernek_id = d.id;
  select coalesce(jsonb_agg(a), '[]'::jsonb) into v_alan from unnest(array['mali', 'yayin', 'protokol', 'toplanti', 'teskilat']) a where oyun.dernek_alan_yetki(d.id, u, a);
  return jsonb_build_object('id', d.id, 'simdi', t, 'rolum', v_rol, 'baskan_mi', d.baskan = u and not d.kapali, 'alanlarim', v_alan,
    'gorevler', oyun.dernek_gorev_katalog(),
    'kurul', jsonb_build_object('sinir', oyun.dernek_yk_siniri(d.id),
      'liste', coalesce((select jsonb_agg(jsonb_build_object('kad', pr.kad, 'ad', coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad), 'rol', m.rol, 'il', i.ad,
            'gorev', case when m.rol = 'baskan' then 'baskan' else coalesce(g.gorev, 'uye') end,
            'gorev_ad', case when m.rol = 'baskan' then 'Başkan' else oyun.dernek_gorev_ad(coalesce(g.gorev, 'uye')) end,
            'ek_alan', coalesce(to_jsonb(g.ek_alan), '[]'::jsonb))
            order by (m.rol = 'baskan') desc, oyun.dernek_gorev_sira(coalesce(g.gorev, 'uye')), m.katilim)
          from oyun.dernek_uyeler m join oyun.profiller pr on pr.id = m.user_id left join oyun.iller i on i.id = pr.il_id
          left join oyun.dernek_yk_gorev g on g.dernek_id = m.dernek_id and g.user_id = m.user_id
         where m.dernek_id = d.id and m.rol in ('baskan', 'yonetim')), '[]'::jsonb),
      'teklifler', case when yk then coalesce((select jsonb_agg(jsonb_build_object('id', v.id, 'kad', oyun.kad(v.hedef), 'ad', oyun.gorunen_ad(v.hedef),
            'gorev', v.gorev, 'gorev_ad', oyun.dernek_gorev_ad(v.gorev), 'zaman', v.zaman, 'son', v.son) order by v.zaman desc)
          from oyun.dernek_yk_teklif v where v.dernek_id = d.id and v.durum = 'bekliyor' and v.son > t), '[]'::jsonb) end,
      'teklifim', (select jsonb_build_object('id', v.id, 'gorev', v.gorev, 'gorev_ad', oyun.dernek_gorev_ad(v.gorev), 'mesaj', v.mesaj,
            'teklif_eden', oyun.gorunen_ad(v.teklif_eden), 'son', v.son)
          from oyun.dernek_yk_teklif v where v.dernek_id = d.id and v.hedef = u and v.durum = 'bekliyor' and v.son > t limit 1)),
    'sohbet', case when uye and not d.kapali then jsonb_build_object('kanal', 'dernek:' || d.id, 'okunmamis', oyun.dm_okunmamis(u, 'dernek:' || d.id, t),
        'yk_kanal', case when yk then 'dyk:' || d.id end, 'yk_okunmamis', case when yk then oyun.dm_okunmamis(u, 'dyk:' || d.id, t) end) end,
    'mali', jsonb_build_object('aidat', coalesce(eko.aidat, 0), 'hafta', h,
      'odedim', exists (select 1 from oyun.dernek_aidat a where a.dernek_id = d.id and a.user_id = u and a.hafta = h),
      'odeyen', (select count(*) from oyun.dernek_aidat a where a.dernek_id = d.id and a.hafta = h),
      'uye', (select count(*) from oyun.dernek_uyeler m where m.dernek_id = d.id),
      'degisim_at', case when eko.aidat_at is not null and eko.aidat_at > t - interval '7 days' then eko.aidat_at + interval '7 days' end,
      'odeyenler', case when uye then coalesce((select jsonb_agg(oyun.kad(a.user_id)) from oyun.dernek_aidat a where a.dernek_id = d.id and a.hafta = h), '[]'::jsonb) end,
      'kalemler', case when yk then coalesce((select jsonb_agg(jsonb_build_object('tur', z.tur, 'gelir', z.gelir, 'gider', z.gider) order by z.gelir + z.gider desc)
          from (select hh.tur, round(sum(greatest(hh.tutar, 0))) gelir, round(sum(greatest(-hh.tutar, 0))) gider
                  from oyun.dernek_hareket hh where hh.dernek_id = d.id and hh.zaman > t - interval '30 days' group by hh.tur) z), '[]'::jsonb) end),
    'vitrin', jsonb_build_object('fiyat', oyun.dernek_vitrin_fiyat(),
      'aktif', (select jsonb_build_object('bas', v.bas, 'bit', v.bit, 'slogan', v.slogan, 'yayinda', v.bas <= t)
                  from oyun.dernek_vitrin v where v.dernek_id = d.id and v.bit > t order by v.bas limit 1)),
    'takip', jsonb_build_object('ben', exists (select 1 from oyun.dernek_takip k where k.dernek_id = d.id and k.user_id = u),
      'sayi', (select count(*) from oyun.dernek_takip k where k.dernek_id = d.id)),
    'yayinlar', coalesce((select jsonb_agg(oyun.dernek_yayin_json(y, u, false) order by y.zaman desc)
        from (select * from oyun.dernek_yayin x where x.dernek_id = d.id and not x.kaldirildi order by x.zaman desc limit 8) y), '[]'::jsonb),
    'toplantilar', case when uye then coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'tur', x.tur, 'baslik', x.baslik, 'gundem', x.gundem, 'bas', x.bas, 'bit', x.bit,
          'canli', t >= x.bas - interval '5 minutes' and t < x.bit, 'bitti', t >= x.bit,
          'katildim', exists (select 1 from oyun.dernek_toplanti_yoklama k where k.toplanti_id = x.id and k.user_id = u),
          'katilim', (select count(*) from oyun.dernek_toplanti_yoklama k where k.toplanti_id = x.id)) order by x.bas desc)
        from (select * from oyun.dernek_toplanti z where z.dernek_id = d.id and not z.iptal and z.bit > t - interval '3 days'
                and (z.tur = 'uye' or yk) order by z.bas desc limit 6) x), '[]'::jsonb) end,
    'oylamalar', case when uye then coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'kapsam', x.kapsam, 'soru', x.soru, 'secenekler', to_jsonb(x.secenekler),
          'bit', x.bit, 'bitti', t >= x.bit, 'oyum', o.secenek, 'oy_hakki', x.kapsam = 'uye' or yk,
          'toplam', (select count(*) from oyun.dernek_oylama_oy v where v.oylama_id = x.id),
          'sonuc', case when o.secenek is not null or t >= x.bit then
            (select jsonb_agg((select count(*) from oyun.dernek_oylama_oy v where v.oylama_id = x.id and v.secenek = s.n) order by s.n)
               from generate_series(1, cardinality(x.secenekler)) s(n)) end) order by x.zaman desc)
        from (select * from oyun.dernek_oylama z where z.dernek_id = d.id and not z.kaldirildi and z.bit > t - interval '7 days'
                and (z.kapsam = 'uye' or yk) order by z.zaman desc limit 6) x
        left join oyun.dernek_oylama_oy o on o.oylama_id = x.id and o.user_id = u), '[]'::jsonb) end,
    'imza', coalesce((select jsonb_agg(oyun.dernek_imza_json(k, u, t) order by k.zaman desc)
        from (select * from oyun.dernek_imza_kampanya x where x.dernek_id = d.id and x.durum <> 'kaldirildi' order by x.zaman desc limit 4) k), '[]'::jsonb),
    'randevular', coalesce((select jsonb_agg(z.j order by z.zaman desc) from (
          select oyun.randevu_json(r, u, t) j, r.zaman from oyun.randevu r
           where ((r.adina_tur = 'dernek' and r.adina_ref = d.id::text) or (r.muhatap_tur = 'dernek' and r.muhatap_ref = d.id::text))
           order by r.zaman desc limit 12) z where z.j is not null), '[]'::jsonb));
end $$;
create or replace function public.dernek_yk_teklif_gonder(p_dernek bigint, p_kad text, p_gorev text default 'uye', p_mesaj text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); d oyun.dernekler; h oyun.profiller;
        v_gorev text := coalesce(nullif(btrim(p_gorev), ''), 'uye'); v_mesaj text := nullif(btrim(coalesce(p_mesaj, '')), ''); v_sinir int; v_rol text;
begin
  select * into d from oyun.dernekler where id = p_dernek and not kapali for update;
  if d.id is null or d.baskan is distinct from p.id then raise exception 'Yönetim kurulu teklifini yalnız derneğin başkanı yapar.'; end if;
  v_sinir := oyun.dernek_gorev_sinir(v_gorev);
  if v_sinir is null then raise exception 'Geçersiz görev.'; end if;
  h := oyun.profil_bul(p_kad);
  if h.id = p.id then raise exception 'Kendine teklif gönderemezsin.'; end if;
  if h.yasakli then raise exception 'Bu oyuncuya teklif gönderilemiyor.'; end if;
  if oyun.engelli(h.id, p.id) then raise exception 'Bu oyuncuya teklif gönderilemiyor.'; end if;
  select m.rol into v_rol from oyun.dernek_uyeler m where m.dernek_id = d.id and m.user_id = h.id;
  if v_rol = 'yonetim' then raise exception '% zaten yönetim kurulunda. Görevini Kurul ekranından değiştirebilirsin.', oyun.gorunen_ad(h.id); end if;
  if exists (select 1 from oyun.dernek_yk_teklif v where v.dernek_id = d.id and v.hedef = h.id and v.durum = 'bekliyor' and v.son > t) then
    raise exception 'Bu oyuncuya yanıt bekleyen bir teklifin zaten var.';
  end if;
  if exists (select 1 from oyun.dernek_yk_teklif v where v.dernek_id = d.id and v.hedef = h.id and v.durum = 'red' and v.yanit_at > t - interval '3 days') then
    raise exception '% son teklifini kabul etmedi. Yeniden teklif için 3 gün beklemelisin.', oyun.gorunen_ad(h.id);
  end if;
  if (select count(*) from oyun.dernek_yk_teklif v where v.dernek_id = d.id and v.zaman > t - interval '24 hours') >= 10 then
    raise exception 'Dernek 24 saatte en çok 10 yönetim kurulu teklifi gönderebilir.';
  end if;
  if (select count(*) from oyun.dernek_uyeler m where m.dernek_id = d.id and m.rol = 'yonetim')
     + (select count(*) from oyun.dernek_yk_teklif v where v.dernek_id = d.id and v.durum = 'bekliyor' and v.son > t) >= oyun.dernek_yk_siniri(d.id) then
    raise exception 'Yönetim kurulu (bekleyen tekliflerle birlikte) dolu: bu üye sayısıyla en fazla % kişi. Her 10 üyede 1 kişi artar (en çok 12).', oyun.dernek_yk_siniri(d.id);
  end if;
  if v_gorev <> 'uye' and (select count(*) from oyun.dernek_yk_gorev g join oyun.dernek_uyeler m on m.dernek_id = g.dernek_id and m.user_id = g.user_id and m.rol = 'yonetim'
                             where g.dernek_id = d.id and g.gorev = v_gorev)
     + (select count(*) from oyun.dernek_yk_teklif v where v.dernek_id = d.id and v.gorev = v_gorev and v.durum = 'bekliyor' and v.son > t) >= v_sinir then
    raise exception '“%” görevi dolu ya da bu görev için bekleyen teklif var.', oyun.dernek_gorev_ad(v_gorev);
  end if;
  if v_mesaj is not null then v_mesaj := oyun.dm_metin(v_mesaj, 3, 300, 'Mesaj'); end if;
  update oyun.dernek_yk_teklif v set durum = 'suresi_doldu', yanit_at = t where v.dernek_id = d.id and v.hedef = h.id and v.durum = 'bekliyor';
  insert into oyun.dernek_yk_teklif(dernek_id, hedef, gorev, mesaj, teklif_eden, zaman, son) values (d.id, h.id, v_gorev, v_mesaj, p.id, t, t + interval '72 hours');
  perform oyun.bildir(h.id, format('“%s” derneği sana yönetim kurulunda “%s” görevini teklif etti. Dernekler ekranından 72 saat içinde yanıtla.', d.ad, oyun.dernek_gorev_ad(v_gorev)), t);
  return public.dernek_merkez(d.id);
end $$;
create or replace function public.dernek_yk_teklif_yanit(p_teklif bigint, p_kabul boolean) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); v oyun.dernek_yk_teklif; d oyun.dernekler; v_rol text; v_gorev text;
begin
  select * into v from oyun.dernek_yk_teklif x where x.id = p_teklif and x.hedef = p.id for update;
  if v.id is null then raise exception 'Teklif bulunamadı.'; end if;
  if v.durum <> 'bekliyor' or v.son <= t then raise exception 'Bu teklifin süresi doldu ya da daha önce yanıtlandı.'; end if;
  select * into d from oyun.dernekler where id = v.dernek_id for update;
  if d.id is null or d.kapali then
    update oyun.dernek_yk_teklif set durum = 'suresi_doldu', yanit_at = t where id = v.id;
    return jsonb_build_object('tamam', false, 'mesaj', 'Dernek kapanmış; teklif geçersiz.');
  end if;
  if not coalesce(p_kabul, false) then
    update oyun.dernek_yk_teklif set durum = 'red', yanit_at = t where id = v.id;
    if d.baskan is not null then perform oyun.bildir(d.baskan, format('%s, “%s” yönetim kurulu teklifini kabul etmedi.', oyun.gorunen_ad(p.id), d.ad), t); end if;
    return jsonb_build_object('tamam', true, 'kabul', false, 'dernek_id', d.id, 'dernek', d.ad);
  end if;
  select m.rol into v_rol from oyun.dernek_uyeler m where m.dernek_id = d.id and m.user_id = p.id;
  if v_rol = 'baskan' then raise exception 'Derneğin başkanısın; ayrıca kurul görevi alamazsın.'; end if;
  if v_rol is null then
    if (select count(*) from oyun.dernek_uyeler m join oyun.dernekler x on x.id = m.dernek_id where m.user_id = p.id and not x.kapali) >= 12 then
      raise exception 'En fazla 12 derneğe üye olabilirsin. Teklifi kabul etmek için önce bir dernekten ayrıl.';
    end if;
    insert into oyun.dernek_uyeler(dernek_id, user_id, rol, katilim, davet_eden) values (d.id, p.id, 'uye', t, v.teklif_eden);
  end if;
  if v_rol is distinct from 'yonetim' and (select count(*) from oyun.dernek_uyeler m where m.dernek_id = d.id and m.rol = 'yonetim') >= oyun.dernek_yk_siniri(d.id) then
    raise exception 'Yönetim kurulu şu an dolu. Başkandan yer açmasını iste.';
  end if;
  v_gorev := v.gorev;
  if v_gorev <> 'uye' and (select count(*) from oyun.dernek_yk_gorev g join oyun.dernek_uyeler m on m.dernek_id = g.dernek_id and m.user_id = g.user_id and m.rol = 'yonetim'
                             where g.dernek_id = d.id and g.gorev = v_gorev and g.user_id <> p.id) >= oyun.dernek_gorev_sinir(v_gorev) then
    v_gorev := 'uye';
  end if;
  update oyun.dernek_uyeler set rol = 'yonetim' where dernek_id = d.id and user_id = p.id;
  insert into oyun.dernek_yk_gorev(dernek_id, user_id, gorev, atayan, zaman) values (d.id, p.id, v_gorev, v.teklif_eden, t)
    on conflict (dernek_id, user_id) do update set gorev = excluded.gorev, atayan = excluded.atayan, zaman = excluded.zaman;
  update oyun.dernek_yk_teklif set durum = 'kabul', yanit_at = t where id = v.id;
  if d.baskan is not null then
    perform oyun.bildir(d.baskan, format('%s, “%s” yönetim kurulu teklifini kabul etti: %s.', oyun.gorunen_ad(p.id), d.ad, oyun.dernek_gorev_ad(v_gorev)), t);
  end if;
  if v_gorev <> 'uye' then
    perform oyun.olay('dernek', format('%s, %s yönetim kuruluna girdi: %s.', oyun.gorunen_ad(p.id), d.ad, oyun.dernek_gorev_ad(v_gorev)), d.merkez_il, null, t);
  end if;
  return jsonb_build_object('tamam', true, 'kabul', true, 'dernek_id', d.id, 'dernek', d.ad, 'gorev_ad', oyun.dernek_gorev_ad(v_gorev));
end $$;
create or replace function public.dernek_yk_teklif_geri(p_teklif bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); v oyun.dernek_yk_teklif; d oyun.dernekler;
begin
  select * into v from oyun.dernek_yk_teklif x where x.id = p_teklif for update;
  select * into d from oyun.dernekler where id = v.dernek_id;
  if v.id is null or d.baskan is distinct from p.id then raise exception 'Teklifi yalnız derneğin başkanı geri çekebilir.'; end if;
  if v.durum <> 'bekliyor' then raise exception 'Bu teklif zaten yanıtlanmış ya da kapanmış.'; end if;
  update oyun.dernek_yk_teklif set durum = 'geri', yanit_at = t where id = v.id;
  return public.dernek_merkez(d.id);
end $$;
create or replace function public.dernek_yk_gorev_ver(p_dernek bigint, p_kad text, p_gorev text, p_ek text[] default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); d oyun.dernekler; h oyun.profiller;
        v_gorev text := coalesce(nullif(btrim(p_gorev), ''), 'uye'); v_ek text[]; v_sinir int;
begin
  select * into d from oyun.dernekler where id = p_dernek and not kapali for update;
  if d.id is null or d.baskan is distinct from p.id then raise exception 'Görev dağılımını yalnız derneğin başkanı yapar.'; end if;
  v_sinir := oyun.dernek_gorev_sinir(v_gorev);
  if v_sinir is null then raise exception 'Geçersiz görev.'; end if;
  h := oyun.profil_bul(p_kad);
  if not exists (select 1 from oyun.dernek_uyeler m where m.dernek_id = d.id and m.user_id = h.id and m.rol = 'yonetim') then
    raise exception 'Bu oyuncu yönetim kurulunda değil. Önce kurula teklif gönder.';
  end if;
  if v_gorev <> 'uye' and (select count(*) from oyun.dernek_yk_gorev g join oyun.dernek_uyeler m on m.dernek_id = g.dernek_id and m.user_id = g.user_id and m.rol = 'yonetim'
                             where g.dernek_id = d.id and g.gorev = v_gorev and g.user_id <> h.id) >= v_sinir then
    raise exception '“%” görevi dolu. Önce o görevdeki kişinin görevini değiştir.', oyun.dernek_gorev_ad(v_gorev);
  end if;
  select coalesce(array_agg(distinct a), '{}') into v_ek from unnest(coalesce(p_ek, '{}'::text[])) a
   where a in ('mali', 'yayin', 'protokol', 'toplanti', 'teskilat') and not (a = any(oyun.dernek_gorev_alanlar(v_gorev)));
  insert into oyun.dernek_yk_gorev(dernek_id, user_id, gorev, ek_alan, atayan, zaman) values (d.id, h.id, v_gorev, v_ek, p.id, t)
    on conflict (dernek_id, user_id) do update set gorev = excluded.gorev, ek_alan = excluded.ek_alan, atayan = excluded.atayan, zaman = excluded.zaman;
  perform oyun.bildir(h.id, format('“%s” yönetim kurulundaki görevin güncellendi: %s.', d.ad, oyun.dernek_gorev_ad(v_gorev)), t);
  return public.dernek_merkez(d.id);
end $$;

-- ---- canlı migration: dernek_merkez_3_yayin_ekonomi_20261222
create or replace function public.dernek_yayin_yaz(p_dernek bigint, p_tur text, p_baslik text, p_metin text,
  p_hedef_tur text default null, p_hedef_ref text default null, p_puan int default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); d oyun.dernekler; v_baslik text; v_metin text; m record; hp oyun.profiller;
        v_ref text := btrim(coalesce(p_hedef_ref, '')); v_htur text := nullif(btrim(coalesce(p_hedef_tur, '')), ''); yeni bigint; v_ad text;
begin
  d := oyun.dernek_alan_zorunlu(p_dernek, p.id, 'yayin');
  if p_tur not in ('bulten', 'rapor', 'odul') then raise exception 'Geçersiz yayın türü.'; end if;
  perform oyun.yazabilir_mi(p, t);
  v_baslik := oyun.dm_metin(p_baslik, 4, 100, 'Başlık');
  v_metin := oyun.dm_metin(p_metin, case p_tur when 'odul' then 20 else 60 end, case p_tur when 'odul' then 1000 else 6000 end, case p_tur when 'odul' then 'Gerekçe' else 'Metin' end);
  if p_tur = 'bulten' then
    if exists (select 1 from oyun.dernek_yayin y where y.dernek_id = d.id and y.tur = 'bulten' and y.zaman > t - interval '20 hours') then
      raise exception 'Dernek günde bir bülten yayımlayabilir.';
    end if;
    v_htur := null; v_ref := null;
  else
    if v_htur is null then raise exception '%', case p_tur when 'rapor' then 'Rapor bir makam, kurum, parti ya da kişi hakkında yazılır; kimin hakkında olduğunu seç.' else 'Ödülün kime verildiğini seç.' end; end if;
    if v_htur = 'kisi' then hp := oyun.profil_bul(v_ref); v_ref := hp.id::text; end if;
    select * into m from oyun.randevu_muhatap(v_htur, v_ref);
    if m.ad is null then raise exception 'Seçtiğin makam, kurum ya da oyuncu bulunamadı.'; end if;
    if v_htur = 'dernek' and v_ref = d.id::text then raise exception 'Dernek kendisi hakkında rapor yazamaz, kendine ödül veremez.'; end if;
    if p_tur = 'odul' and m.yetkili = p.id and v_htur = 'kisi' then raise exception 'Kendine ödül veremezsin.'; end if;
    if p_tur = 'rapor' then
      if p_puan is null or p_puan < 1 or p_puan > 10 then raise exception 'Rapor notu 1 ile 10 arasında olmalı.'; end if;
      if exists (select 1 from oyun.dernek_yayin y where y.dernek_id = d.id and y.tur = 'rapor' and y.zaman > t - interval '3 days') then
        raise exception 'Dernek 3 günde bir rapor yayımlayabilir.';
      end if;
    else
      if exists (select 1 from oyun.dernek_yayin y where y.dernek_id = d.id and y.tur = 'odul' and y.zaman > t - interval '14 days') then
        raise exception 'Dernek 14 günde bir ödül verebilir.';
      end if;
    end if;
    v_ad := m.ad;
  end if;
  insert into oyun.dernek_yayin(dernek_id, tur, baslik, metin, hedef_tur, hedef_ref, hedef_ad, puan, yazan, zaman)
    values (d.id, p_tur, v_baslik, v_metin, v_htur, nullif(v_ref, ''), v_ad, case when p_tur = 'rapor' then p_puan end, p.id, t) returning id into yeni;
  insert into oyun.bildirimler(user_id, zaman, metin)
    select z.uid, t, format('%s %s: “%s”. Dernekler › %s › Yayınlar.', d.ad,
             case p_tur when 'bulten' then 'yeni bülten yayımladı' when 'rapor' then format('%s hakkında rapor yayımladı', v_ad) else format('%s için ödül açıkladı', v_ad) end, v_baslik, d.ad)
      from (select m2.user_id uid from oyun.dernek_uyeler m2 where m2.dernek_id = d.id union select k.user_id from oyun.dernek_takip k where k.dernek_id = d.id) z
      join oyun.profiller pr on pr.id = z.uid and not pr.yasakli where z.uid <> p.id;
  if p_tur <> 'bulten' then
    if m.yetkili is not null and m.yetkili <> p.id then
      perform oyun.bildir(m.yetkili, format('%s %s: “%s”.', d.ad, case p_tur when 'rapor' then format('%s hakkında 10 üzerinden %s notla rapor yayımladı', v_ad, p_puan)
        else format('%s için ödül açıkladı', v_ad) end, v_baslik), t);
    end if;
  end if;
  perform oyun.olay('dernek', case p_tur when 'bulten' then format('%s bülten yayımladı: “%s”.', d.ad, v_baslik)
      when 'rapor' then format('%s, %s hakkında rapor yayımladı (not: %s/10): “%s”.', d.ad, v_ad, p_puan, v_baslik)
      else format('%s, %s için ödül açıkladı: “%s”.', d.ad, v_ad, v_baslik) end, d.merkez_il, null, t);
  update oyun.profiller set son_mesaj = t where id = p.id;
  return public.dernek_merkez(d.id) || jsonb_build_object('yeni_yayin', yeni);
end $$;
create or replace function public.dernek_yayin_oku(p_id bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare u uuid := auth.uid(); t timestamptz := oyun.simdi(); y oyun.dernek_yayin;
begin
  if u is null then raise exception 'Giriş yapmalısın.'; end if;
  select * into y from oyun.dernek_yayin where id = p_id and not kaldirildi;
  if y.id is null then raise exception 'Bu yayın kaldırılmış ya da bulunamadı.'; end if;
  insert into oyun.dernek_yayin_iz(yayin_id, user_id, zaman) values (y.id, u, t) on conflict do nothing;
  if found then update oyun.dernek_yayin set okunma = okunma + 1 where id = y.id returning * into y; end if;
  return oyun.dernek_yayin_json(y, u, true) || jsonb_build_object(
    'kaldirabilir', oyun.dernek_alan_yetki(y.dernek_id, u, 'yayin'), 'mod', oyun.yetkili(u, 'sikayet'));
end $$;
create or replace function public.dernek_yayin_alkis(p_id bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); y oyun.dernek_yayin; v_once boolean;
begin
  select * into y from oyun.dernek_yayin where id = p_id and not kaldirildi for update;
  if y.id is null then raise exception 'Bu yayın kaldırılmış ya da bulunamadı.'; end if;
  select i.alkis into v_once from oyun.dernek_yayin_iz i where i.yayin_id = y.id and i.user_id = p.id;
  insert into oyun.dernek_yayin_iz(yayin_id, user_id, alkis, zaman) values (y.id, p.id, true, t)
    on conflict (yayin_id, user_id) do update set alkis = not oyun.dernek_yayin_iz.alkis;
  update oyun.dernek_yayin set alkis = greatest(0, alkis + case when coalesce(v_once, false) then -1 else 1 end),
         okunma = okunma + case when v_once is null then 1 else 0 end where id = y.id returning * into y;
  return oyun.dernek_yayin_json(y, p.id, false);
end $$;
create or replace function public.dernek_yayin_kaldir(p_id bigint, p_gerekce text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); y oyun.dernek_yayin; g text := btrim(coalesce(p_gerekce, '')); v_mod boolean;
begin
  select * into y from oyun.dernek_yayin where id = p_id for update;
  if y.id is null or y.kaldirildi then raise exception 'Yayın bulunamadı ya da zaten kaldırılmış.'; end if;
  v_mod := not oyun.dernek_alan_yetki(y.dernek_id, p.id, 'yayin');
  if v_mod then
    if not oyun.yetkili(p.id, 'sikayet') then raise exception 'Yayını derneğin başkanı, başkan yardımcısı ya da basın ve yayın sorumlusu kaldırabilir.'; end if;
    if char_length(g) < 10 or char_length(g) > 300 then raise exception 'Gerekçe 10-300 karakter olmalı (yayımlayan görür).'; end if;
  end if;
  update oyun.dernek_yayin set kaldirildi = true where id = y.id;
  if v_mod then
    if y.yazan is not null then
      perform oyun.bildir(y.yazan, format('Dernek yayının kaldırıldı: “%s”. Sebep: %s İtiraz için Yönetime Yaz''ı kullan.', left(y.baslik, 80), g), t);
    end if;
    perform oyun.mod_log(p, 'icerik_kaldir', oyun.kad(y.yazan), format('dernek yayını #%s · “%s” · %s', y.id, left(y.baslik, 60), left(g, 120)));
  end if;
  return jsonb_build_object('tamam', true, 'dernek_id', y.dernek_id);
end $$;
create or replace function public.dernek_yayinlar(p_dernek bigint default null, p_once bigint default null, p_limit int default 20) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare u uuid := auth.uid(); lim int := least(greatest(coalesce(p_limit, 20), 5), 40);
begin
  if u is null then raise exception 'Giriş yapmalısın.'; end if;
  return coalesce((select jsonb_agg(oyun.dernek_yayin_json(y, u, false) order by y.id desc)
    from (select x.* from oyun.dernek_yayin x join oyun.dernekler d on d.id = x.dernek_id and not d.kapali
           where not x.kaldirildi and (p_dernek is null or x.dernek_id = p_dernek) and (p_once is null or x.id < p_once)
           order by x.id desc limit lim) y), '[]'::jsonb);
end $$;
create or replace function public.dernek_takip_et(p_dernek bigint, p_takip boolean default true) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); d oyun.dernekler;
begin
  select * into d from oyun.dernekler where id = p_dernek and not kapali;
  if d.id is null then raise exception 'Dernek bulunamadı.'; end if;
  if coalesce(p_takip, true) then
    if (select count(*) from oyun.dernek_takip k where k.user_id = p.id) >= 40 then raise exception 'En fazla 40 derneği takip edebilirsin.'; end if;
    insert into oyun.dernek_takip(dernek_id, user_id, zaman) values (d.id, p.id, t) on conflict do nothing;
  else
    delete from oyun.dernek_takip k where k.dernek_id = d.id and k.user_id = p.id;
  end if;
  return jsonb_build_object('ben', coalesce(p_takip, true), 'sayi', (select count(*) from oyun.dernek_takip k where k.dernek_id = d.id));
end $$;
create or replace function public.dernek_aidat_belirle(p_dernek bigint, p_tutar numeric) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); d oyun.dernekler; v_tutar numeric := round(coalesce(p_tutar, 0)); e oyun.dernek_ekonomi;
begin
  d := oyun.dernek_alan_zorunlu(p_dernek, p.id, 'mali');
  if v_tutar <> 0 and (v_tutar < 100 or v_tutar > 5000 or v_tutar % 50 <> 0) then raise exception 'Haftalık aidat 0 (aidat yok) ya da 100 – 5.000 ₺ arasında, 50''nin katı olmalı.'; end if;
  select * into e from oyun.dernek_ekonomi x where x.dernek_id = d.id for update;
  if e.dernek_id is not null and e.aidat = v_tutar then raise exception 'Aidat zaten bu tutarda.'; end if;
  if e.aidat_at is not null and e.aidat_at > t - interval '7 days' then
    raise exception 'Aidat haftada bir kez değiştirilebilir. Yeniden değiştirme: %.', to_char((e.aidat_at + interval '7 days') at time zone 'Europe/Istanbul', 'DD.MM HH24:MI');
  end if;
  insert into oyun.dernek_ekonomi(dernek_id, aidat, aidat_at) values (d.id, v_tutar, t)
    on conflict (dernek_id) do update set aidat = excluded.aidat, aidat_at = excluded.aidat_at;
  insert into oyun.bildirimler(user_id, zaman, metin)
    select m.user_id, t, case when v_tutar > 0 then format('“%s” haftalık aidatı %s ₺ olarak belirledi. Aidat gönüllüdür; ödeyen üye o hafta “aidatlı üye” görünür.', d.ad, oyun.tl(v_tutar))
                              else format('“%s” haftalık aidatı kaldırdı.', d.ad) end
      from oyun.dernek_uyeler m join oyun.profiller pr on pr.id = m.user_id and not pr.yasakli where m.dernek_id = d.id and m.user_id <> p.id;
  return public.dernek_merkez(d.id);
end $$;
create or replace function public.dernek_aidat_ode(p_dernek bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); d oyun.dernekler; v_tutar numeric; h date;
begin
  select * into d from oyun.dernekler where id = p_dernek and not kapali for update;
  if d.id is null then raise exception 'Dernek bulunamadı.'; end if;
  if not exists (select 1 from oyun.dernek_uyeler m where m.dernek_id = d.id and m.user_id = p.id) then raise exception 'Aidat ödemek için derneğin üyesi olmalısın.'; end if;
  select e.aidat into v_tutar from oyun.dernek_ekonomi e where e.dernek_id = d.id;
  if coalesce(v_tutar, 0) <= 0 then raise exception 'Bu derneğin aidatı yok.'; end if;
  h := oyun.arena_hafta(t);
  if exists (select 1 from oyun.dernek_aidat a where a.dernek_id = d.id and a.user_id = p.id and a.hafta = h) then raise exception 'Bu haftanın aidatını zaten ödedin.'; end if;
  perform oyun.para_islem(p.id, -v_tutar, 'dernek', format('%s haftalık aidat', d.ad), t);
  update oyun.dernekler set kasa = kasa + v_tutar where id = d.id;
  insert into oyun.dernek_hareket(dernek_id, zaman, tutar, tur, aciklama, user_id) values (d.id, t, v_tutar, 'aidat', format('%s aidatını ödedi', oyun.gorunen_ad(p.id)), p.id);
  insert into oyun.dernek_aidat(dernek_id, user_id, hafta, tutar, zaman) values (d.id, p.id, h, v_tutar, t);
  return public.dernek_merkez(d.id);
end $$;
create or replace function public.dernek_vitrin_al(p_dernek bigint, p_gun int, p_slogan text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); d oyun.dernekler; v_bedel numeric; v_slogan text; v_yuva int; v_bas timestamptz;
begin
  d := oyun.dernek_alan_zorunlu(p_dernek, p.id, 'mali');
  if p_gun not in (1, 3, 7) then raise exception 'Vitrin süresi 1, 3 ya da 7 gün olabilir.'; end if;
  v_slogan := oyun.dm_metin(p_slogan, 10, 90, 'Tanıtım cümlesi');
  perform pg_advisory_xact_lock(hashtext('dernek_vitrin'));
  select * into d from oyun.dernekler where id = p_dernek and not kapali for update;
  if exists (select 1 from oyun.dernek_vitrin v where v.dernek_id = d.id and v.bit > t) then raise exception 'Derneğin vitrinde yayında ya da sırada bir tanıtımı zaten var.'; end if;
  v_bedel := (oyun.dernek_vitrin_fiyat()->>(p_gun::text))::numeric;
  if d.kasa < v_bedel then raise exception 'Dernek kasasında yeterli para yok (% ₺ gerekli, kasada % ₺ var).', oyun.tl(v_bedel), oyun.tl(d.kasa); end if;
  select s.n, greatest(t, coalesce((select max(v.bit) from oyun.dernek_vitrin v where v.yuva = s.n and v.bit > t), t)) into v_yuva, v_bas
    from generate_series(1, 5) s(n) order by 2, 1 limit 1;
  if v_bas > t + interval '7 days' then raise exception 'Vitrin sırası çok dolu; birkaç gün sonra yeniden dene.'; end if;
  update oyun.dernekler set kasa = kasa - v_bedel where id = d.id;
  insert into oyun.dernek_hareket(dernek_id, zaman, tutar, tur, aciklama, user_id) values (d.id, t, -v_bedel, 'tanitim', format('Vitrin tanıtımı (%s gün)', p_gun), p.id);
  insert into oyun.dernek_vitrin(dernek_id, yuva, bas, bit, bedel, slogan, acan, zaman) values (d.id, v_yuva, v_bas, v_bas + make_interval(days => p_gun), v_bedel, v_slogan, p.id, t);
  return public.dernek_merkez(d.id);
end $$;

-- ---- canlı migration: dernek_merkez_4_gundem_izin_20261222
create or replace function public.dernek_toplanti_ac(p_dernek bigint, p_tur text, p_baslik text, p_gundem text, p_bas timestamptz, p_sure int default 45) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); d oyun.dernekler; v_baslik text; v_gundem text := nullif(btrim(coalesce(p_gundem, '')), ''); v_bit timestamptz;
begin
  d := oyun.dernek_alan_zorunlu(p_dernek, p.id, 'toplanti');
  if p_tur not in ('uye', 'yk') then raise exception 'Geçersiz toplantı türü.'; end if;
  if coalesce(p_sure, 0) not in (30, 45, 60, 90) then raise exception 'Toplantı süresi 30, 45, 60 ya da 90 dakika olabilir.'; end if;
  if p_bas is null or p_bas < t + interval '10 minutes' then raise exception 'Toplantı en erken 10 dakika sonrasına konabilir.'; end if;
  if p_bas > t + interval '7 days' then raise exception 'Toplantı en fazla 7 gün sonrasına planlanabilir.'; end if;
  v_baslik := oyun.dm_metin(p_baslik, 4, 100, 'Başlık');
  if v_gundem is not null then v_gundem := oyun.dm_metin(v_gundem, 5, 1000, 'Gündem'); end if;
  v_bit := p_bas + make_interval(mins => p_sure);
  if exists (select 1 from oyun.dernek_toplanti x where x.dernek_id = d.id and not x.iptal and x.tur = p_tur and x.bas < v_bit and x.bit > p_bas) then
    raise exception 'Bu saatte derneğin aynı türde başka bir toplantısı var.';
  end if;
  if (select count(*) from oyun.dernek_toplanti x where x.dernek_id = d.id and not x.iptal and x.bit > t) >= 4 then
    raise exception 'Derneğin planlanmış 4 toplantısı var; yenisi için birinin bitmesini bekle ya da birini iptal et.';
  end if;
  insert into oyun.dernek_toplanti(dernek_id, tur, baslik, gundem, bas, bit, acan, zaman) values (d.id, p_tur, v_baslik, v_gundem, p_bas, v_bit, p.id, t);
  insert into oyun.bildirimler(user_id, zaman, metin)
    select m.user_id, t, format('“%s” %s toplantısı: “%s” · %s. Saatinde Dernekler › %s › Gündem''den salona gir.', d.ad,
             case p_tur when 'yk' then 'yönetim kurulu' else 'üye' end, v_baslik, to_char(p_bas at time zone 'Europe/Istanbul', 'DD.MM HH24:MI'), d.ad)
      from oyun.dernek_uyeler m join oyun.profiller pr on pr.id = m.user_id and not pr.yasakli
     where m.dernek_id = d.id and m.user_id <> p.id and (p_tur = 'uye' or m.rol in ('baskan', 'yonetim'));
  return public.dernek_merkez(d.id);
end $$;
create or replace function public.dernek_toplanti_katil(p_id bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); x oyun.dernek_toplanti; v_rol text;
begin
  select * into x from oyun.dernek_toplanti where id = p_id;
  if x.id is null or x.iptal then raise exception 'Toplantı bulunamadı ya da iptal edildi.'; end if;
  select m.rol into v_rol from oyun.dernek_uyeler m join oyun.dernekler d on d.id = m.dernek_id and not d.kapali where m.dernek_id = x.dernek_id and m.user_id = p.id;
  if v_rol is null then raise exception 'Toplantıya yalnız derneğin üyeleri katılabilir.'; end if;
  if x.tur = 'yk' and v_rol not in ('baskan', 'yonetim') then raise exception 'Bu toplantı yönetim kuruluna özeldir.'; end if;
  if t < x.bas - interval '5 minutes' then raise exception 'Toplantı salonu % saatinde açılır.', to_char((x.bas - interval '5 minutes') at time zone 'Europe/Istanbul', 'DD.MM HH24:MI'); end if;
  if t < x.bit then
    insert into oyun.dernek_toplanti_yoklama(toplanti_id, user_id, zaman) values (x.id, p.id, t) on conflict do nothing;
  end if;
  return jsonb_build_object('kanal', case when x.tur = 'yk' then 'dyk:' else 'dernek:' end || x.dernek_id, 'canli', t < x.bit, 'bit', x.bit, 'baslik', x.baslik);
end $$;
create or replace function public.dernek_toplanti_iptal(p_id bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); x oyun.dernek_toplanti; d oyun.dernekler;
begin
  select * into x from oyun.dernek_toplanti where id = p_id for update;
  if x.id is null or x.iptal then raise exception 'Toplantı bulunamadı ya da zaten iptal edilmiş.'; end if;
  d := oyun.dernek_alan_zorunlu(x.dernek_id, p.id, 'toplanti');
  if x.bas <= t then raise exception 'Başlamış toplantı iptal edilemez.'; end if;
  update oyun.dernek_toplanti set iptal = true where id = x.id;
  insert into oyun.bildirimler(user_id, zaman, metin)
    select m.user_id, t, format('“%s” toplantısı iptal edildi: “%s”.', d.ad, x.baslik)
      from oyun.dernek_uyeler m where m.dernek_id = d.id and m.user_id <> p.id and (x.tur = 'uye' or m.rol in ('baskan', 'yonetim'));
  return public.dernek_merkez(d.id);
end $$;
create or replace function public.dernek_oylama_ac(p_dernek bigint, p_kapsam text, p_soru text, p_secenekler text[], p_saat int default 24) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); d oyun.dernekler; v_soru text; v_sec text[] := '{}'; s text;
begin
  d := oyun.dernek_alan_zorunlu(p_dernek, p.id, 'toplanti');
  if p_kapsam not in ('uye', 'yk') then raise exception 'Geçersiz oylama kapsamı.'; end if;
  if coalesce(p_saat, 0) not in (12, 24, 48, 72) then raise exception 'Oylama süresi 12, 24, 48 ya da 72 saat olabilir.'; end if;
  v_soru := oyun.dm_metin(p_soru, 8, 200, 'Soru');
  foreach s in array coalesce(p_secenekler, '{}'::text[]) loop
    if btrim(coalesce(s, '')) <> '' then v_sec := v_sec || oyun.dm_metin(s, 1, 60, 'Seçenek'); end if;
  end loop;
  if cardinality(v_sec) < 2 or cardinality(v_sec) > 5 then raise exception 'Oylamada 2 ile 5 arasında seçenek olmalı.'; end if;
  if (select count(distinct lower(z)) from unnest(v_sec) z) <> cardinality(v_sec) then raise exception 'Seçenekler birbirinden farklı olmalı.'; end if;
  if (select count(*) from oyun.dernek_oylama x where x.dernek_id = d.id and not x.kaldirildi and x.bit > t) >= 2 then raise exception 'Dernekte aynı anda en çok 2 açık oylama olabilir.'; end if;
  insert into oyun.dernek_oylama(dernek_id, kapsam, soru, secenekler, bit, acan, zaman) values (d.id, p_kapsam, v_soru, v_sec, t + make_interval(hours => p_saat), p.id, t);
  insert into oyun.bildirimler(user_id, zaman, metin)
    select m.user_id, t, format('“%s” oylama açtı: “%s”. Dernekler › %s › Gündem''den oyunu kullan.', d.ad, v_soru, d.ad)
      from oyun.dernek_uyeler m join oyun.profiller pr on pr.id = m.user_id and not pr.yasakli
     where m.dernek_id = d.id and m.user_id <> p.id and (p_kapsam = 'uye' or m.rol in ('baskan', 'yonetim'));
  return public.dernek_merkez(d.id);
end $$;
create or replace function public.dernek_oylama_oy(p_id bigint, p_secenek int) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); x oyun.dernek_oylama; v_rol text; v_katilim timestamptz;
begin
  select * into x from oyun.dernek_oylama where id = p_id and not kaldirildi;
  if x.id is null then raise exception 'Oylama bulunamadı.'; end if;
  if x.bit <= t then raise exception 'Oylama sona erdi.'; end if;
  select m.rol, m.katilim into v_rol, v_katilim from oyun.dernek_uyeler m join oyun.dernekler d on d.id = m.dernek_id and not d.kapali where m.dernek_id = x.dernek_id and m.user_id = p.id;
  if v_rol is null then raise exception 'Oy kullanmak için derneğin üyesi olmalısın.'; end if;
  if x.kapsam = 'yk' and v_rol not in ('baskan', 'yonetim') then raise exception 'Bu oylama yönetim kuruluna özeldir.'; end if;
  if x.kapsam = 'uye' and v_katilim > x.zaman then raise exception 'Oylama açıldıktan sonra üye olanlar bu oylamada oy kullanamaz.'; end if;
  if p_secenek is null or p_secenek < 1 or p_secenek > cardinality(x.secenekler) then raise exception 'Geçersiz seçenek.'; end if;
  insert into oyun.dernek_oylama_oy(oylama_id, user_id, secenek, zaman) values (x.id, p.id, p_secenek, t);
  return public.dernek_merkez(x.dernek_id);
exception when unique_violation then
  raise exception 'Bu oylamada zaten oy kullandın.';
end $$;
create or replace function public.dernek_imza_ac(p_dernek bigint, p_baslik text, p_metin text, p_muh_tur text, p_muh_ref text, p_hedef int) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); d oyun.dernekler; v_baslik text; v_metin text; m record;
begin
  d := oyun.dernek_alan_zorunlu(p_dernek, p.id, 'protokol');
  if coalesce(p_hedef, 0) not in (25, 50, 100, 250, 500) then raise exception 'İmza hedefi 25, 50, 100, 250 ya da 500 olabilir.'; end if;
  if p_muh_tur = 'kisi' then raise exception 'İmza kampanyası bir makama, kuruma ya da partiye yapılır.'; end if;
  select * into m from oyun.randevu_muhatap(p_muh_tur, btrim(coalesce(p_muh_ref, '')));
  if m.ad is null then raise exception 'Kampanyanın muhatabı olan makam ya da kurum bulunamadı.'; end if;
  if p_muh_tur = 'dernek' and btrim(p_muh_ref) = d.id::text then raise exception 'Dernek kendisine imza kampanyası açamaz.'; end if;
  perform oyun.yazabilir_mi(p, t);
  v_baslik := oyun.dm_metin(p_baslik, 8, 120, 'Başlık');
  v_metin := oyun.dm_metin(p_metin, 40, 2000, 'Talep metni');
  if exists (select 1 from oyun.dernek_imza_kampanya k where k.dernek_id = d.id and k.durum = 'acik' and k.bit > t) then
    raise exception 'Derneğin açık bir imza kampanyası var; yenisi için bitmesini bekle.';
  end if;
  if exists (select 1 from oyun.dernek_imza_kampanya k where k.dernek_id = d.id and k.zaman > t - interval '48 hours') then
    raise exception 'Dernek 48 saatte bir imza kampanyası başlatabilir.';
  end if;
  insert into oyun.dernek_imza_kampanya(dernek_id, baslik, metin, muhatap_tur, muhatap_ref, muhatap_ad, hedef, bit, acan, zaman)
    values (d.id, v_baslik, v_metin, p_muh_tur, btrim(p_muh_ref), m.ad, p_hedef, t + interval '7 days', p.id, t);
  perform oyun.olay('dernek', format('%s, %s için imza kampanyası başlattı: “%s” (hedef %s imza).', d.ad, m.ad, v_baslik, p_hedef), d.merkez_il, null, t);
  update oyun.profiller set son_mesaj = t where id = p.id;
  return public.dernek_merkez(d.id);
end $$;
create or replace function public.dernek_imzala(p_id bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); k oyun.dernek_imza_kampanya; uy text; m record; d oyun.dernekler;
begin
  uy := oyun.uyari(p, t);
  if uy is not null then raise exception '%', uy; end if;
  select * into k from oyun.dernek_imza_kampanya where id = p_id for update;
  if k.id is null or k.durum = 'kaldirildi' then raise exception 'İmza kampanyası bulunamadı.'; end if;
  if k.durum <> 'acik' or k.bit <= t then raise exception 'Bu kampanya imzaya kapandı.'; end if;
  insert into oyun.dernek_imza(kampanya_id, user_id, zaman) values (k.id, p.id, t) on conflict do nothing;
  if not found then raise exception 'Bu kampanyayı zaten imzaladın.'; end if;
  update oyun.dernek_imza_kampanya set imza = imza + 1 where id = k.id returning * into k;
  if k.imza >= k.hedef then
    update oyun.dernek_imza_kampanya set durum = 'teslim', teslim_at = t where id = k.id returning * into k;
    select * into d from oyun.dernekler where id = k.dernek_id;
    select * into m from oyun.randevu_muhatap(k.muhatap_tur, k.muhatap_ref);
    if m.yetkili is not null then
      perform oyun.bildir(m.yetkili, format('“%s” imza kampanyası %s imzayla sana (%s) teslim edildi · %s. Dernekler › Kampanyalar bölümünden yanıtla; yanıtın herkese açıklanır.', k.baslik, k.imza, k.muhatap_ad, d.ad), t);
    end if;
    if d.baskan is not null then perform oyun.bildir(d.baskan, format('İmza kampanyan hedefe ulaştı; muhatabına (%s) teslim edildi: “%s”.', k.muhatap_ad, k.baslik), t); end if;
    perform oyun.olay('dernek', format('%s imza kampanyası %s imzayla hedefe ulaştı; muhatabı %s: “%s”.', d.ad, k.imza, k.muhatap_ad, k.baslik), d.merkez_il, null, t);
  end if;
  return oyun.dernek_imza_json(k, p.id, t);
end $$;
create or replace function public.dernek_imza_yanit(p_id bigint, p_sonuc text, p_metin text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); k oyun.dernek_imza_kampanya; m record; d oyun.dernekler; v_metin text; sad text;
begin
  select * into k from oyun.dernek_imza_kampanya where id = p_id for update;
  if k.id is null or k.durum <> 'teslim' then raise exception 'Yanıt bekleyen böyle bir kampanya yok.'; end if;
  select * into m from oyun.randevu_muhatap(k.muhatap_tur, k.muhatap_ref);
  if m.yetkili is distinct from p.id then raise exception 'Bu kampanyayı yalnız % yetkilisi yanıtlayabilir.', k.muhatap_ad; end if;
  if p_sonuc not in ('olumlu', 'degerlendirilecek', 'olumsuz') then raise exception 'Geçersiz sonuç.'; end if;
  v_metin := oyun.dm_metin(p_metin, 20, 1000, 'Yanıt');
  update oyun.dernek_imza_kampanya set durum = 'yanitlandi', yanit = v_metin, yanit_sonuc = p_sonuc, yanitlayan = p.id, yanit_at = t where id = k.id returning * into k;
  select * into d from oyun.dernekler where id = k.dernek_id;
  sad := case p_sonuc when 'olumlu' then 'olumlu karşıladı' when 'olumsuz' then 'kabul etmedi' else 'değerlendirmeye aldı' end;
  if d.baskan is not null then perform oyun.bildir(d.baskan, format('%s, “%s” imza kampanyasını %s. Yanıt: %s', k.muhatap_ad, k.baslik, sad, left(v_metin, 200)), t); end if;
  perform oyun.olay('dernek', format('%s, %s imzalı “%s” kampanyasını (%s) %s.', k.muhatap_ad, k.imza, k.baslik, d.ad, sad), d.merkez_il, null, t);
  return oyun.dernek_imza_json(k, p.id, t);
end $$;
create or replace function public.dernek_imza_kaldir(p_id bigint, p_gerekce text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.yetki_zorunlu('sikayet'); t timestamptz := oyun.simdi(); k oyun.dernek_imza_kampanya; g text := btrim(coalesce(p_gerekce, ''));
begin
  if char_length(g) < 10 or char_length(g) > 300 then raise exception 'Gerekçe 10-300 karakter olmalı (başlatan görür).'; end if;
  select * into k from oyun.dernek_imza_kampanya where id = p_id for update;
  if k.id is null or k.durum = 'kaldirildi' then raise exception 'Kampanya bulunamadı ya da zaten kaldırılmış.'; end if;
  update oyun.dernek_imza_kampanya set durum = 'kaldirildi' where id = k.id;
  if k.acan is not null then
    perform oyun.bildir(k.acan, format('İmza kampanyan yayından kaldırıldı: “%s”. Sebep: %s İtiraz için Yönetime Yaz''ı kullan.', left(k.baslik, 80), g), t);
  end if;
  perform oyun.mod_log(p, 'icerik_kaldir', oyun.kad(k.acan), format('imza kampanyası #%s · “%s” · %s', k.id, left(k.baslik, 60), left(g, 120)));
  return jsonb_build_object('tamam', true);
end $$;
create or replace function public.dernek_ozetim() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare u uuid := auth.uid(); t timestamptz := oyun.simdi();
begin
  if u is null then raise exception 'Giriş yapmalısın.'; end if;
  return jsonb_build_object('simdi', t,
    'teklifler', coalesce((select jsonb_agg(jsonb_build_object('id', v.id, 'dernek', oyun.dernek_json(v.dernek_id), 'gorev', v.gorev, 'gorev_ad', oyun.dernek_gorev_ad(v.gorev),
          'mesaj', v.mesaj, 'teklif_eden', oyun.gorunen_ad(v.teklif_eden), 'son', v.son) order by v.zaman desc)
        from oyun.dernek_yk_teklif v join oyun.dernekler d on d.id = v.dernek_id and not d.kapali where v.hedef = u and v.durum = 'bekliyor' and v.son > t), '[]'::jsonb),
    'sohbetler', coalesce((select jsonb_agg(z.j order by z.sira, z.ad) from (
          select d.ad, 0 sira, jsonb_build_object('kanal', 'dernek:' || d.id, 'tur', 'dernek', 'dernek_id', d.id, 'ad', d.ad, 'alan', d.alan,
                   'okunmamis', oyun.dm_okunmamis(u, 'dernek:' || d.id, t)) j
            from oyun.dernek_uyeler m join oyun.dernekler d on d.id = m.dernek_id and not d.kapali where m.user_id = u
          union all
          select d.ad, 1, jsonb_build_object('kanal', 'dyk:' || d.id, 'tur', 'dyk', 'dernek_id', d.id, 'ad', d.ad || ' · Yönetim Kurulu', 'alan', d.alan,
                   'okunmamis', oyun.dm_okunmamis(u, 'dyk:' || d.id, t))
            from oyun.dernek_uyeler m join oyun.dernekler d on d.id = m.dernek_id and not d.kapali where m.user_id = u and m.rol in ('baskan', 'yonetim')) z), '[]'::jsonb),
    'vitrin', coalesce((select jsonb_agg(jsonb_build_object('dernek', oyun.dernek_json(v.dernek_id), 'slogan', v.slogan, 'bit', v.bit,
          'uye', (select count(*) from oyun.dernek_uyeler m where m.dernek_id = v.dernek_id),
          'uyesiyim', exists (select 1 from oyun.dernek_uyeler m where m.dernek_id = v.dernek_id and m.user_id = u)) order by v.yuva)
        from oyun.dernek_vitrin v join oyun.dernekler d on d.id = v.dernek_id and not d.kapali where v.bas <= t and v.bit > t), '[]'::jsonb),
    'imza', coalesce((select jsonb_agg(oyun.dernek_imza_json(k, u, t) order by (k.durum = 'acik') desc, k.zaman desc)
        from (select x.* from oyun.dernek_imza_kampanya x join oyun.dernekler d on d.id = x.dernek_id and not d.kapali
               where (x.durum = 'acik' and x.bit > t) or (x.durum in ('teslim', 'yanitlandi') and x.zaman > t - interval '14 days')
               order by (x.durum = 'acik') desc, x.zaman desc limit 20) k), '[]'::jsonb),
    'yayin', coalesce((select jsonb_agg(oyun.dernek_yayin_json(y, u, false) order by y.id desc)
        from (select x.* from oyun.dernek_yayin x join oyun.dernekler d on d.id = x.dernek_id and not d.kapali where not x.kaldirildi order by x.id desc limit 12) y), '[]'::jsonb),
    'takip', coalesce((select jsonb_agg(k.dernek_id) from oyun.dernek_takip k where k.user_id = u), '[]'::jsonb));
end $$;
create or replace function oyun.dernek_merkez_tick() returns integer
language plpgsql security definer set search_path = '' as $$
declare t timestamptz := oyun.simdi(); x record; n int := 0;
begin
  if not pg_try_advisory_xact_lock(hashtext('oyun.dernek_merkez_tick')) then return 0; end if;
  update oyun.dernek_yk_teklif set durum = 'suresi_doldu', yanit_at = t where durum = 'bekliyor' and son <= t;
  update oyun.dernek_imza_kampanya set durum = 'suresi_doldu' where durum = 'acik' and bit <= t;
  for x in select z.id, z.dernek_id, z.tur, z.baslik, z.bit, d.ad dernek_ad, d.kapali
             from oyun.dernek_toplanti z join oyun.dernekler d on d.id = z.dernek_id
            where not z.duyuruldu and not z.iptal and z.bas <= t + interval '5 minutes' order by z.bas limit 20 loop
    update oyun.dernek_toplanti set duyuruldu = true where id = x.id;
    if not x.kapali and x.bit > t then
      insert into oyun.bildirimler(user_id, zaman, metin)
        select m.user_id, t, format('“%s” toplantısı başlıyor: “%s”. Dernekler › %s › Gündem › Salona gir.', x.dernek_ad, x.baslik, x.dernek_ad)
          from oyun.dernek_uyeler m join oyun.profiller pr on pr.id = m.user_id and not pr.yasakli
         where m.dernek_id = x.dernek_id and (x.tur = 'uye' or m.rol in ('baskan', 'yonetim'));
    end if;
    n := n + 1;
  end loop;
  return n;
end $$;
do $izin$
declare r record;
begin
  for r in select p.oid::regprocedure::text imza, n.nspname from pg_proc p join pg_namespace n on n.oid = p.pronamespace
            where (n.nspname = 'oyun' and p.proname in ('dernek_gorev_alanlar','dernek_gorev_katalog','dernek_gorev_ad','dernek_gorev_sinir','dernek_gorev_sira','dernek_alan_ad2',
                     'dernek_alan_yetki','dernek_alan_zorunlu','dernek_yk_gorev_tg','dm_kanal_coz','dm_kanal_baslik','dm_kanal_hata','dm_kanal_yazabilir','dm_okunmamis',
                     'dernek_yayin_json','dernek_vitrin_fiyat','dernek_imza_json','dernek_merkez_tick'))
               or (n.nspname = 'public' and p.proname in ('dernek_merkez','dernek_ozetim','dernek_yk_teklif_gonder','dernek_yk_teklif_yanit','dernek_yk_teklif_geri','dernek_yk_gorev_ver',
                     'dernek_yayin_yaz','dernek_yayin_oku','dernek_yayin_alkis','dernek_yayin_kaldir','dernek_yayinlar','dernek_takip_et',
                     'dernek_aidat_belirle','dernek_aidat_ode','dernek_vitrin_al','dernek_toplanti_ac','dernek_toplanti_katil','dernek_toplanti_iptal',
                     'dernek_oylama_ac','dernek_oylama_oy','dernek_imza_ac','dernek_imzala','dernek_imza_yanit','dernek_imza_kaldir')) loop
    execute format('revoke all on function %s from public, anon, authenticated', r.imza);
    if r.nspname = 'public' then execute format('grant execute on function %s to authenticated', r.imza); end if;
    if exists (select 1 from pg_roles where rolname = 'service_role') then execute format('grant execute on function %s to service_role', r.imza); end if;
  end loop;
end $izin$;

-- ---- canlı migration: dernek_merkez_5_aidat_zamanlayici_20261222
create or replace function public.dernek_aidat_belirle(p_dernek bigint, p_tutar numeric) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); d oyun.dernekler; v_tutar numeric := round(coalesce(p_tutar, 0)); e oyun.dernek_ekonomi;
begin
  d := oyun.dernek_alan_zorunlu(p_dernek, p.id, 'mali');
  if v_tutar <> 0 and (v_tutar < 100 or v_tutar > 5000 or v_tutar % 50 <> 0) then raise exception 'Haftalık aidat 0 (aidat yok) ya da 100 – 5.000 ₺ arasında, 50''nin katı olmalı.'; end if;
  select * into e from oyun.dernek_ekonomi x where x.dernek_id = d.id for update;
  if e.dernek_id is not null and e.aidat = v_tutar then raise exception 'Aidat zaten bu tutarda.'; end if;
  if e.aidat_at is not null and e.aidat_at > t - interval '7 days' then
    raise exception 'Aidat haftada bir kez değiştirilebilir. Yeniden değiştirme: %.', to_char((e.aidat_at + interval '7 days') at time zone 'Europe/Istanbul', 'DD.MM HH24:MI');
  end if;
  insert into oyun.dernek_ekonomi(dernek_id, aidat, aidat_at) values (d.id, v_tutar, t)
    on conflict (dernek_id) do update set aidat = excluded.aidat, aidat_at = excluded.aidat_at;
  -- Üyelere toplu bildirim gönderilmez (bildirim kalabalığı olmasın); aidat dernek sayfasında görünür.
  return public.dernek_merkez(d.id);
end $$;
insert into oyun.zamanlayici_adim(adim, sira, aktif, komut, ofset_dk, periyot_dk)
select 'randevu', 136, true, 'select oyun.randevu_tick()', 0, 1
where not exists (select 1 from oyun.zamanlayici_adim where adim = 'randevu');
insert into oyun.zamanlayici_adim(adim, sira, aktif, komut, ofset_dk, periyot_dk)
select 'dernek_merkez', 136, true, 'select oyun.dernek_merkez_tick()', 0, 1
where not exists (select 1 from oyun.zamanlayici_adim where adim = 'dernek_merkez');
