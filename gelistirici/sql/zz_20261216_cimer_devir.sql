-- =====================================================================
--  16.12.2026 · CİMER BAŞVURU DEVRİ (HAVALE)
--  Muhatap makam, başvurunun kendi görev alanına girmediğini düşünüyorsa
--  gerekçe yazarak ilgili kuruma devreder (gerçekteki CİMER havalesi gibi).
--  Örnek: Sağlık Bakanlığı'na gelen "Sakarya'da hastane yolu bozuk" başvurusu
--  Sakarya Valiliği'ne devredilir; başvuru o andan itibaren valinin önüne düşer.
--
--  Kurallar (yayın ölçeği):
--   • Devri yalnız o an başvuruyu yanıtlayabilen makam yapar (CB başvurularında
--     Cumhurbaşkanı yardımcıları da dahil). Sonuçlanmış başvuru devredilemez.
--   • En çok 2 devir. Başvuru daha önce bulunduğu bir kuruma geri devredilemez
--     (kurumlar arası top çevirme olmaz).
--   • Gerekçe zorunlu (10–300 karakter), küfür süzgecinden geçer.
--   • Devirde 72 saatlik yanıt süresi yeni kurum için baştan başlar; kurum
--     karnesinde gecikme ve ortalama süre de devir anından sayılır.
--   • Başvurana ve yeni makama bildirim gider; devir geçmişi başvuruda görünür.
--   • Milletvekiline gönderilen (imza kampanyası) başvurular devredilemez.
--  Yalnız ekler; oyuncu verisi silinmez. Tekrar çalıştırmak güvenlidir.
-- =====================================================================

alter table oyun.cimer_basvuru add column if not exists devir_sayisi smallint not null default 0;
alter table oyun.cimer_basvuru add column if not exists devir_at    timestamptz;
alter table oyun.cimer_basvuru add column if not exists devir_eden  uuid;

create table if not exists oyun.cimer_devir(
  id            bigserial primary key,
  basvuru_id    bigint not null references oyun.cimer_basvuru(id) on delete cascade,
  sira          smallint not null,
  eski_hedef    text not null,
  eski_bakanlik text,
  eski_il       smallint,
  eski_kurum    text not null,
  yeni_hedef    text not null,
  yeni_bakanlik text,
  yeni_il       smallint,
  yeni_kurum    text not null,
  devreden      uuid not null references oyun.profiller(id),
  gerekce       text not null,
  zaman         timestamptz not null default now()
);
create index if not exists cimer_devir_basvuru on oyun.cimer_devir(basvuru_id, sira);
alter table oyun.cimer_devir enable row level security;
revoke all on oyun.cimer_devir from public, anon, authenticated;
revoke all on sequence oyun.cimer_devir_id_seq from public, anon, authenticated;

-- Hedef üçlüsünden kurum adı (kayıt oluşmadan önce de ad üretebilmek için)
create or replace function oyun.cimer_kurum_ad3(p_hedef text, p_bakanlik text, p_il smallint)
returns text language sql stable set search_path to '' as $$
  select case p_hedef
    when 'cb' then 'Cumhurbaşkanlığı'
    when 'bakanlik' then coalesce((select ad from oyun.bakanliklar where kod = p_bakanlik), p_bakanlik)
    when 'belediye' then coalesce((select ad from oyun.iller where id = p_il), '') || ' Belediyesi'
    when 'valilik' then coalesce((select ad from oyun.iller where id = p_il), '') || ' Valiliği'
    else p_hedef end
$$;

-- Hedef üçlüsünün bugünkü muhatabı (devirden önce "yine bana döner mi?" denetimi için)
-- plpgsql: gövde kurulum sırasında doğrulanmaz; valilik tablosu bu modülden sonra kurulsa da kurulum kırılmaz.
create or replace function oyun.cimer_muhatap3(p_hedef text, p_bakanlik text, p_il smallint)
returns uuid language plpgsql stable set search_path to '' as $$
begin
  return (select case p_hedef
    when 'cb' then (select user_id from oyun.makamlar where tur = 'cb' and bit is null order by bas desc limit 1)
    when 'bakanlik' then coalesce(
        (select user_id from oyun.makamlar where tur = 'bakan' and bakanlik = p_bakanlik and bit is null order by bas desc limit 1),
        (select user_id from oyun.makamlar where tur = 'cb' and bit is null order by bas desc limit 1))
    when 'belediye' then (select user_id from oyun.makamlar where tur = 'bel' and il_id = p_il and bit is null order by bas desc limit 1)
    when 'valilik' then (select a.hedef from oyun.icisleri_atama a
        where a.il_id = p_il and a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > oyun.simdi())
        order by a.id desc limit 1) end);
end $$;

-- Başvurunun devir geçmişi (başvuran ve makam görür)
create or replace function oyun.cimer_devir_json(p_id bigint)
returns jsonb language sql stable set search_path to '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('sira', d.sira, 'eski', d.eski_kurum, 'yeni', d.yeni_kurum,
           'devreden', oyun.kad(d.devreden), 'gerekce', d.gerekce, 'zaman', d.zaman) order by d.sira), '[]'::jsonb)
    from oyun.cimer_devir d where d.basvuru_id = p_id
$$;

-- Temel: başvuruyu kim yanıtlayabilir (03.12.2026'da canlıya ayrı yamayla girmişti; kurulum
-- kaynağında tanımlı olmadığı için burada da kurulur — canlıdaki gövdeyle birebir aynıdır).
create or replace function oyun.cimer_yanitlayabilir(b oyun.cimer_basvuru, u uuid)
returns boolean language sql stable set search_path to '' as $$
  select u is not null and (
    oyun.cimer_muhatap(b) = u
    or (oyun.cimer_muhatap(b) = (select user_id from oyun.makamlar where tur = 'cb' and bit is null order by bas desc limit 1)
        and exists (select 1 from oyun.makamlar where tur = 'cb_yardimcisi' and user_id = u and bit is null)))
$$;
revoke all on function oyun.cimer_yanitlayabilir(oyun.cimer_basvuru, uuid) from public, anon, authenticated;

-- Başvuruyu ilgili kuruma devret (havale)
create or replace function public.cimer_devret(p_id bigint, p_hedef text, p_bakanlik text, p_il int, p_gerekce text)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); b oyun.cimer_basvuru;
        g text := btrim(coalesce(p_gerekce, '')); bk text; il smallint; eski text; yeni text; muh uuid; s smallint;
begin
  select * into b from oyun.cimer_basvuru where id = p_id for update;
  if b.id is null then raise exception 'Başvuru bulunamadı.'; end if;
  if not oyun.cimer_yanitlayabilir(b, p.id) then raise exception 'Bu başvuruyu devretme yetkin yok; devri yalnız başvurunun geldiği makam yapabilir.'; end if;
  if b.durum = 'sonuclandi' then raise exception 'Sonuçlanmış başvuru devredilemez.'; end if;
  if b.hedef = 'mv' then raise exception 'Milletvekiline gönderilen başvuru devredilemez.'; end if;
  if b.devir_sayisi >= 2 then raise exception 'Bu başvuru en çok iki kez devredilebilir; bu hakkı doldurmuş. Başvuruyu yanıtlaman gerekiyor.'; end if;

  if p_hedef not in ('cb', 'bakanlik', 'belediye', 'valilik') then raise exception 'Devredilecek kurumu seç: bir bakanlık, valilik, belediye ya da Cumhurbaşkanlığı.'; end if;
  bk := case when p_hedef = 'bakanlik' then p_bakanlik end;
  il := case when p_hedef in ('belediye', 'valilik') then p_il::smallint end;
  if p_hedef = 'bakanlik' and not exists (select 1 from oyun.bakanliklar where kod = bk and coalesce(aktif, true)) then raise exception 'Bakanlık seç.'; end if;
  if p_hedef in ('belediye', 'valilik') and not exists (select 1 from oyun.iller where id = il) then raise exception 'İl seç.'; end if;

  if b.hedef = p_hedef and b.bakanlik is not distinct from bk and b.il_id is not distinct from il then
    raise exception 'Başvuru zaten bu kurumda.'; end if;
  if exists (select 1 from oyun.cimer_devir d where d.basvuru_id = b.id
               and d.eski_hedef = p_hedef and d.eski_bakanlik is not distinct from bk and d.eski_il is not distinct from il) then
    raise exception 'Bu başvuru daha önce % kurumundaydı; geri devredilemez.', oyun.cimer_kurum_ad3(p_hedef, bk, il); end if;

  muh := oyun.cimer_muhatap3(p_hedef, bk, il);
  if muh = p.id then raise exception 'Bu kurumun başvuruları da sana geliyor; devredersen başvuru yine sana döner.'; end if;

  if char_length(g) not between 10 and 300 then raise exception 'Devir gerekçesi 10–300 karakter olmalı; başvuranın neden bu kuruma yönlendirildiğini yaz.'; end if;
  if oyun.kufurlu(g) then raise exception 'Devir gerekçende uygunsuz bir ifade var.'; end if;

  eski := oyun.cimer_kurum_ad(b);
  yeni := oyun.cimer_kurum_ad3(p_hedef, bk, il);
  s := b.devir_sayisi + 1;

  insert into oyun.cimer_devir(basvuru_id, sira, eski_hedef, eski_bakanlik, eski_il, eski_kurum,
                               yeni_hedef, yeni_bakanlik, yeni_il, yeni_kurum, devreden, gerekce, zaman)
  values (b.id, s, b.hedef, b.bakanlik, b.il_id, eski, p_hedef, bk, il, yeni, p.id, g, t);

  update oyun.cimer_basvuru
     set hedef = p_hedef, bakanlik = bk, il_id = il,
         durum = 'bekliyor', okundu_at = null,
         devir_sayisi = s, devir_at = t, devir_eden = p.id
   where id = b.id;

  perform oyun.bildir(b.gonderen, format('CİMER: “%s” başvurun %s tarafından %s kurumuna devredildi. Gerekçe: %s', b.konu, eski, yeni, g), t);
  if muh is not null then
    perform oyun.bildir(muh, format('CİMER: %s, “%s” başvurusunu %s kurumuna devretti. Gerekçe: %s', eski, b.konu, yeni, g), t);
  end if;
  return jsonb_build_object('tamam', true, 'kurum', yeni, 'muhatap_var', muh is not null);
end $$;

revoke all on function public.cimer_devret(bigint, text, text, int, text) from public, anon;
grant execute on function public.cimer_devret(bigint, text, text, int, text) to authenticated;
revoke all on function oyun.cimer_kurum_ad3(text, text, smallint), oyun.cimer_muhatap3(text, text, smallint),
  oyun.cimer_devir_json(bigint) from public, anon, authenticated;

-- cimer_json: süre devirden sonra baştan sayılır + devir geçmişi ve devir yetkisi
do $y$
begin
  perform oyun._yama('oyun.cimer_json(oyun.cimer_basvuru,uuid)',
    $x$'suresi_gecti', b.durum <> 'sonuclandi' and b.zaman < oyun.simdi() - interval '72 hours',$x$,
    $x$'suresi_gecti', b.durum <> 'sonuclandi' and coalesce(b.devir_at, b.zaman) < oyun.simdi() - interval '72 hours',
    'devir_sayisi', b.devir_sayisi, 'devir_at', b.devir_at, 'devir', oyun.cimer_devir_json(b.id),
    'devredebilirim', b.durum <> 'sonuclandi' and b.hedef <> 'mv' and b.devir_sayisi < 2 and oyun.cimer_yanitlayabilir(b, ben), /*CIMER_DEVIR*/$x$,
    'CIMER_DEVIR', true);
end $y$;

-- Kurum karnesi: gecikme ve ortalama süre devir anından sayılır
do $y$
begin
  perform oyun._yama('public.cimer_karne()',
    $x$count(*) filter (where durum <> 'sonuclandi' and zaman < oyun.simdi() - interval '72 hours') geciken,$x$,
    $x$count(*) filter (where durum <> 'sonuclandi' and coalesce(devir_at, zaman) < oyun.simdi() - interval '72 hours') geciken, /*CIMER_DEVIR_KARNE*/$x$,
    'CIMER_DEVIR_KARNE', true);
  perform oyun._yama('public.cimer_karne()',
    $x$round(avg(extract(epoch from cevap_at - zaman) / 3600) filter (where durum = 'sonuclandi'), 1) ort_saat,$x$,
    $x$round(avg(extract(epoch from cevap_at - coalesce(devir_at, zaman)) / 3600) filter (where durum = 'sonuclandi'), 1) ort_saat, /*CIMER_DEVIR_SURE*/$x$,
    'CIMER_DEVIR_SURE', true);
end $y$;
