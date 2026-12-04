-- =====================================================================
--  04.12.2026 · 2026.12.04-1
--  1) HOŞ GELDİN KIDEMİ KALDIRILDI (Ercan: "Hoşgeldin diyene kıdem olayını gerekirse kaldır")
--     Şikâyet: "yeni gelene hoş geldin demek kıdemi artırmıyor". Canlıda bulunan sebep: 291 karşılamanın
--     64'ünde kıdem verilmedi (kişi başı günlük 2 kıdem tavanı ve ilk 3 kişi / 3 günlük hesap / aynı cihaz
--     şartları), ama bildirim yine "+0,5 kıdem" diyordu. Ödül sohbette "hoş geldin" yağmurunu da
--     besliyordu. Karşılama duyurusu ve yeni oyuncuya giden "X sana hoş geldin dedi" bildirimi kalır;
--     kıdem verilmez, kıdem vaadi metinlerden kalkar. Daha önce verilmiş kıdem geri alınmaz.
--  2) KURUMSAL HUKUK DANIŞMANLIĞI AÇILDI + KURUM TALEBİ
--     Şikâyet: "Kurumuma gelen danışmanlık teklifleri — bu teklifi nasıl vereceğim?" Sebep:
--     oyun.hukuk_ayar.danismanlik_acik kapalıydı (30.11'de "web ekranı yayına girince değerlendirilecek"
--     diye bırakılmıştı); büro sahibi teklif gönderemiyordu, kurum tarafı boş liste görüyordu.
--     · danismanlik_acik açılır; 8 büro sahibine bildirim.
--     · Kurum yetkilisi (GB, hukuk/mali yetkili GBY, şirket yöneticisi) bir bürodan teklif İSTEYEBİLİR:
--       oyun.hukuk_danismanlik_talep + public.hukuk_danismanlik_talep / _talepler / _kurumlarim.
--       Talep para taşımaz; büro sahibine bildirim gider, teklifi yine büro verir (eski akış aynı).
--       Sınırlar (binlerce oyuncu): aynı büro+kurum 72 saatte 1, kurum başına 24 saatte 5,
--       kişi başına 24 saatte 10; kendi bürosundan / yan hesabın bürosundan isteyemez.
-- =====================================================================

-- ---------- 1) Hoş geldin kıdemi ----------
insert into oyun.kidem_kaynak (kod, ad, puan, gunluk_tavan, sira)
values ('karsilama', 'Yeni oyuncuya hoş geldin demek (kıdem verilmez)', 0, 0, 40)
on conflict (kod) do update set puan = 0, gunluk_tavan = 0, ad = excluded.ad;

create or replace function oyun.karsilama_odul_ver(p_yeni uuid, p_kars uuid, p_yol text, t timestamptz)
returns boolean
language plpgsql
security definer
set search_path to ''
as $function$
declare a oyun.yeni_oyuncu_ayar; k oyun.karsilama; kp oyun.profiller; ad text;
begin
  -- 04.12.2026: kıdem ödülü kaldırıldı; yalnız yeni oyuncuya "hoş geldin dedi" bildirimi (ilk N kişi) ve istatistik.
  select * into a from oyun.yeni_oyuncu_ayar where id;
  if not coalesce(a.aktif and a.karsilama_aktif, false) or p_yeni = p_kars then return false; end if;
  select * into k from oyun.karsilama where user_id = p_yeni for update;
  if k.user_id is null or t > k.zaman + make_interval(hours => a.karsilama_saat) or k.odul >= a.karsilama_kisi then return false; end if;
  select * into kp from oyun.profiller where id = p_kars;
  if kp.id is null or kp.yasakli then return false; end if;
  insert into oyun.karsilama_odul (yeni, karsilayan, zaman, yol) values (p_yeni, p_kars, t, p_yol) on conflict do nothing;
  if not found then return false; end if;
  update oyun.karsilama set odul = odul + 1 where user_id = p_yeni;
  ad := coalesce(nullif(btrim(kp.ad_soyad), ''), kp.kad);
  perform oyun.bildir(p_yeni, format('%s sana hoş geldin dedi%s. Sohbete dön, bir cevap yaz!', ad,
    case when p_yol = 'yanit' then ' (mesajını yanıtladı)' else ' (sana özel mesaj attı)' end), t);
  return true;
end $function$;

create or replace function oyun.karsilama_mesaj_tg()
returns trigger
language plpgsql
security definer
set search_path to ''
as $function$
declare a oyun.yeni_oyuncu_ayar; p oyun.profiller; ad text; il text; hedef uuid; alinti text;
begin
  if coalesce(new.gorevli, false) or coalesce(new.gizli, false) or new.user_id is null then return null; end if;
  if not (new.kanal = 'genel' or new.kanal like 'il:%' or new.kanal like 'parti:%') then return null; end if;
  select * into a from oyun.yeni_oyuncu_ayar where id;
  if not coalesce(a.aktif and a.karsilama_aktif, false) then return null; end if;
  begin
    select * into p from oyun.profiller where id = new.user_id;
    if p.id is not null and p.olusturma > new.zaman - interval '72 hours' and not coalesce(p.yonetici, false) and not p.yasakli then
      insert into oyun.karsilama (user_id, ilk_mesaj, kanal, zaman) values (p.id, new.id, new.kanal, new.zaman) on conflict do nothing;
      if found then
        ad := coalesce(nullif(btrim(p.ad_soyad), ''), p.kad);
        select i.ad into il from oyun.iller i where i.id = p.il_id;
        alinti := left(regexp_replace(coalesce(new.metin, ''), '\s+', ' ', 'g'), 70);
        -- 04.12.2026: kıdem vaadi kaldırıldı.
        if new.kanal = 'genel' then
          perform oyun.canlilik_mesaj('genel', format('👋 %s (%s) oyuna yeni katıldı ve ilk mesajını yazdı: “%s”. Mesajını yanıtlayarak hoş geldin diyebilirsin.',
            ad, coalesce(il, 'Türkiye'), alinti));
        else
          perform oyun.canlilik_mesaj(new.kanal, format('👋 %s aramıza yeni katıldı. Mesajını yanıtlayarak hoş geldin diyebilirsin.', ad));
        end if;
      end if;
    end if;
    if new.yanit_id is not null then
      select m.user_id into hedef from oyun.mesajlar m where m.id = new.yanit_id;
      if hedef is not null and hedef <> new.user_id and exists (select 1 from oyun.karsilama k where k.user_id = hedef) then
        perform oyun.karsilama_odul_ver(hedef, new.user_id, 'yanit', new.zaman);
      end if;
    end if;
  exception when others then
    raise warning 'karsilama_mesaj: %', sqlerrm;
  end;
  return null;
end $function$;

-- ---------- 2) Kurumsal hukuk danışmanlığı: kurum talebi ----------
create table if not exists oyun.hukuk_danismanlik_talep (
  id bigserial primary key,
  buro_id bigint not null references oyun.hukuk_burolari(id),
  kurum_tur text not null check (kurum_tur in ('parti', 'sirket')),
  kurum_id bigint not null,
  kurum_ad text not null,
  gun integer not null default 30 check (gun in (7, 15, 30)),
  aciklama text not null default '',
  isteyen uuid not null,
  zaman timestamptz not null default now()
);
create index if not exists hukuk_danismanlik_talep_buro_ix on oyun.hukuk_danismanlik_talep (buro_id, zaman desc);
create index if not exists hukuk_danismanlik_talep_kurum_ix on oyun.hukuk_danismanlik_talep (kurum_tur, kurum_id, zaman desc);
create index if not exists hukuk_danismanlik_talep_isteyen_ix on oyun.hukuk_danismanlik_talep (isteyen, zaman desc);
alter table oyun.hukuk_danismanlik_talep enable row level security;

-- Oyuncunun kurum adına hukuk sözleşmesi imzalayabildiği kurumlar.
create or replace function public.hukuk_danismanlik_kurumlarim()
returns jsonb
language plpgsql
stable security definer
set search_path to ''
as $function$
declare p oyun.profiller := oyun.profilim();
begin
  return coalesce((select jsonb_agg(jsonb_build_object('tur', x.tur, 'id', x.id, 'ad', x.ad,
      'sozlesmeli', exists (select 1 from oyun.hukuk_danismanlik s where s.kurum_tur = x.tur and s.kurum_id = x.id and s.durum = 'aktif'))
      order by x.tur, x.ad)
    from (
      select 'parti'::text tur, pa.id, pa.ad from oyun.partiler pa
       where not pa.kapali and (pa.gb = p.id or exists (select 1 from oyun.parti_gby_yetki y
             where y.parti_id = pa.id and y.user_id = p.id and y.aktif and y.yetki in ('hukuk', 'mali')))
      union
      select 'sirket'::text, s.id, s.ad from oyun.sirketler s
       where s.aktif and (s.yonetici = p.id or s.kurucu = p.id
             or exists (select 1 from oyun.sirket_ortaklari o where o.sirket_id = s.id and o.user_id = p.id and o.pay >= 50))
         and oyun.sirket_yonetici_mi(s.id, p.id)
    ) x), '[]'::jsonb);
end $function$;

create or replace function public.hukuk_danismanlik_talep(p_buro bigint, p_kurum_tur text, p_kurum_id bigint, p_gun integer default 30, p_aciklama text default '')
returns jsonb
language plpgsql
security definer
set search_path to ''
as $function$
declare p oyun.profiller := oyun.profilim(); a oyun.hukuk_ayar; b oyun.hukuk_burolari; ad text; yid bigint; t timestamptz := oyun.simdi(); n text;
begin
  select * into a from oyun.hukuk_ayar where id = 1;
  if not coalesce(a.danismanlik_acik, false) then raise exception 'Kurumsal hukuk danışmanlığı şu anda kapalı.'; end if;
  if p_gun not in (7, 15, 30) then raise exception 'Sözleşme süresi 7, 15 ya da 30 gün olabilir.'; end if;
  if p_kurum_tur not in ('parti', 'sirket') then raise exception 'Danışmanlık yalnız şirketler ve siyasi partiler için istenebilir.'; end if;
  if not oyun.hukuk_kurum_yetkili(p_kurum_tur, p_kurum_id, p.id) then
    raise exception 'Bu kurum adına danışmanlık isteme yetkin yok. Partide genel başkan ya da hukuk/mali yetkili genel başkan yardımcısı, şirkette yönetici olmalısın.'; end if;
  select * into b from oyun.hukuk_burolari where id = p_buro;
  if b.id is null or not b.aktif then raise exception 'Hukuk bürosu bulunamadı ya da faal değil.'; end if;
  if exists (select 1 from oyun.hukuk_buro_uyeleri y where y.buro_id = b.id and y.avukat_id = p.id and y.durum in ('aktif', 'davet'))
     or b.kurucu = p.id or oyun.bagli_hesap_mi(p.id, b.kurucu) then
    raise exception 'Çıkar çatışması: bağlı olduğun hukuk bürosundan kurum adına danışmanlık isteyemezsin.'; end if;
  if p_kurum_tur = 'parti' then select pa.ad into ad from oyun.partiler pa where pa.id = p_kurum_id;
  else select s.ad into ad from oyun.sirketler s where s.id = p_kurum_id; end if;
  if exists (select 1 from oyun.hukuk_danismanlik s where s.kurum_tur = p_kurum_tur and s.kurum_id = p_kurum_id and s.durum = 'aktif') then
    raise exception 'Bu kurumun süren bir danışmanlık sözleşmesi var.'; end if;
  if exists (select 1 from oyun.hukuk_danismanlik s where s.buro_id = b.id and s.kurum_tur = p_kurum_tur and s.kurum_id = p_kurum_id and s.durum = 'teklif') then
    raise exception 'Bu büronun kurumuna bekleyen bir teklifi zaten var. Adliye › Kurumuma gelen danışmanlık teklifleri bölümünden yanıtlayabilirsin.'; end if;
  if exists (select 1 from oyun.hukuk_danismanlik_talep x where x.buro_id = b.id and x.kurum_tur = p_kurum_tur and x.kurum_id = p_kurum_id and x.zaman > t - interval '72 hours') then
    raise exception 'Bu bürodan kurumun için son 72 saatte zaten teklif istendi. Büronun yanıtını bekle.'; end if;
  if (select count(*) from oyun.hukuk_danismanlik_talep x where x.kurum_tur = p_kurum_tur and x.kurum_id = p_kurum_id and x.zaman > t - interval '24 hours') >= 5 then
    raise exception 'Bir kurum için 24 saatte en çok 5 bürodan teklif istenebilir.'; end if;
  if (select count(*) from oyun.hukuk_danismanlik_talep x where x.isteyen = p.id and x.zaman > t - interval '24 hours') >= 10 then
    raise exception '24 saatte en çok 10 danışmanlık talebi gönderebilirsin.'; end if;
  n := left(btrim(regexp_replace(coalesce(p_aciklama, ''), '\s+', ' ', 'g')), 300);
  insert into oyun.hukuk_danismanlik_talep (buro_id, kurum_tur, kurum_id, kurum_ad, gun, aciklama, isteyen, zaman)
  values (b.id, p_kurum_tur, p_kurum_id, ad, p_gun, n, p.id, t) returning id into yid;
  perform oyun.bildir(b.kurucu, format('%s (%s) büronuzdan %s günlük hukuk danışmanlığı teklifi istiyor%s. Teklif vermek için: (Adliye › Hukuk bürom › Kurumsal danışmanlık).',
    ad, case when p_kurum_tur = 'parti' then 'siyasi parti' else 'şirket' end, p_gun,
    case when n <> '' then format(': “%s”', n) else '' end), t);
  return jsonb_build_object('tamam', true, 'id', yid);
end $function$;

-- Büro sahibine gelen talepler (son 7 gün).
create or replace function public.hukuk_danismanlik_talepler()
returns jsonb
language plpgsql
stable security definer
set search_path to ''
as $function$
declare p oyun.profiller := oyun.profilim(); b oyun.hukuk_burolari := oyun.hukuk_buro_sahibi(p.id);
begin
  if b.id is null then return '[]'::jsonb; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'kurum_tur', x.kurum_tur, 'kurum_id', x.kurum_id, 'kurum', x.kurum_ad,
      'gun', x.gun, 'aciklama', x.aciklama, 'zaman', x.zaman,
      'isteyen', coalesce(nullif(btrim(ip.ad_soyad), ''), ip.kad),
      'teklif_verildi', exists (select 1 from oyun.hukuk_danismanlik s where s.buro_id = b.id and s.kurum_tur = x.kurum_tur and s.kurum_id = x.kurum_id and s.olusturma >= x.zaman),
      'sozlesmeli', exists (select 1 from oyun.hukuk_danismanlik s where s.kurum_tur = x.kurum_tur and s.kurum_id = x.kurum_id and s.durum = 'aktif'))
      order by x.zaman desc)
    from (select * from oyun.hukuk_danismanlik_talep x where x.buro_id = b.id and x.zaman > oyun.simdi() - interval '7 days' order by x.zaman desc limit 50) x
    left join oyun.profiller ip on ip.id = x.isteyen), '[]'::jsonb);
end $function$;

revoke all on function public.hukuk_danismanlik_kurumlarim() from public, anon;
revoke all on function public.hukuk_danismanlik_talep(bigint, text, bigint, integer, text) from public, anon;
revoke all on function public.hukuk_danismanlik_talepler() from public, anon;
grant execute on function public.hukuk_danismanlik_kurumlarim() to authenticated;
grant execute on function public.hukuk_danismanlik_talep(bigint, text, bigint, integer, text) to authenticated;
grant execute on function public.hukuk_danismanlik_talepler() to authenticated;

-- Danışmanlığı aç (yalnız kapalıysa; büro sahiplerine bir kez haber).
do $ac$
declare t timestamptz := oyun.simdi();
begin
  if not coalesce((select danismanlik_acik from oyun.hukuk_ayar where id = 1), true) then
    update oyun.hukuk_ayar set danismanlik_acik = true where id = 1;
    perform oyun.bildir(b.kurucu, 'Kurumsal hukuk danışmanlığı açıldı: büron şirketlere ve siyasi partilere 7, 15 ya da 30 günlük danışmanlık teklif edebilir. Bedel kurum kasasından büro kasasına geçer. (Adliye › Hukuk bürom › Kurumsal danışmanlık)', t)
      from oyun.hukuk_burolari b where b.aktif;
  end if;
end
$ac$;
