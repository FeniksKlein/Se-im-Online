-- 28.11.2026 — MASAK KAPSAM GENİŞLETME (Finans Masası)
-- Yeni şüpheli işlem türleri: takipte_aktarim, hesap_bosaltma, buyuk_devir, muzayede_asiri, elle (görevlinin açtığı dosya).
-- Yeni araçlar: masak_liste (tür/arama/sayfa), masak_dosya_ac, masak_mali_dosya, masak_ayar_kaydet (kurucu).
-- El koyma artık cüzdan yetmezse devlet bankası vadesiz hesabından da tahsil eder.
-- Oyuncu verisi değiştirilmez; izin listeleri yalnız genişler. zz_20261128_masak_finans_masasi.sql'den SONRA gelir.

alter table oyun.guvenlik_ayar add column if not exists masak_devir_esik numeric not null default 500000;
alter table oyun.masak add column if not exists acan uuid;
alter table oyun.masak add column if not exists banka_el_koyulan numeric;
alter table oyun.masak drop constraint if exists masak_tur_check;
alter table oyun.masak add constraint masak_tur_check check (tur = any (array[
  'ani_servet','tekrarlayan_ticaret','parti_harcama','ihale_kayirma','kredi_sermaye','davet_suistimal',
  'buyuk_havale','yeni_hesap_aktarim','para_toplama','sik_aktarim',
  'takipte_aktarim','hesap_bosaltma','buyuk_devir','muzayede_asiri','elle']));

create or replace function oyun.masak_tur_ad(p text) returns text language sql immutable set search_path to '' as $$
  select case p when 'ani_servet' then 'Ani servet artışı'
                when 'tekrarlayan_ticaret' then 'Tekrarlayan karşılıklı ticaret'
                when 'parti_harcama' then 'Büyük parti harcaması'
                when 'ihale_kayirma' then 'Aynı partiye ihale'
                when 'kredi_sermaye' then 'Krediden hemen sonra şirkete sermaye'
                when 'davet_suistimal' then 'Şüpheli davet zinciri'
                when 'buyuk_havale' then 'Büyük para transferi'
                when 'yeni_hesap_aktarim' then 'Yeni hesaba yüklü para'
                when 'para_toplama' then 'Çok kişiden para toplama'
                when 'sik_aktarim' then 'Sık tekrarlanan aktarım'
                when 'takipte_aktarim' then 'Borcu takipteyken para kaçırma'
                when 'hesap_bosaltma' then 'Hesabı boşaltma'
                when 'buyuk_devir' then 'Büyük bedelli devir'
                when 'muzayede_asiri' then 'Müzayedede değerinin çok üstünde satış'
                when 'elle' then 'Görevlinin açtığı dosya'
                else p end $$;

-- Eski uygulama türü kendi sözlüğünden çevirir; bilmediği türlerde sunucudan gelen Türkçe adı gösterir.
create or replace function oyun.masak_tur_eski(p text) returns text language sql immutable set search_path to '' as $$
  select case when p in ('ani_servet','tekrarlayan_ticaret','parti_harcama','ihale_kayirma','kredi_sermaye','davet_suistimal') then p else oyun.masak_tur_ad(p) end $$;

-- ---------------------------------------------------------------- Aktarım denetimi (havale, hediye, oyuncu bankası, FAST)
create or replace function oyun.masak_aktarim(g uuid, a uuid, p_tutar numeric, p_kanal text, p_zaman timestamptz default null)
returns void language plpgsql security definer set search_path to '' as $$
declare t timestamptz := oyun.simdi(); e numeric; esik numeric; kanal text; z text; n int; top numeric; ng int; kalan numeric;
begin
  if g is null or a is null or g = a or coalesce(p_tutar, 0) <= 0 then return; end if;
  if not coalesce((select masak from oyun.guvenlik_ayar where id = 1), true) then return; end if;
  if exists (select 1 from oyun.profiller where id = g and yonetici) then return; end if;  -- kurucu ödemeleri
  e := coalesce((select endeks from oyun.ulke where id = 1), 1);
  esik := coalesce((select masak_havale_esik from oyun.guvenlik_ayar where id = 1), 250000) * e;
  kanal := case p_kanal when 'havale' then 'banka havalesi' when 'hediye' then 'hediye' when 'oyb' then 'oyuncu bankası havalesi' when 'fast' then 'bankalar arası FAST' else p_kanal end;
  z := to_char(coalesce(p_zaman, t) at time zone 'Europe/Istanbul', 'DD.MM HH24:MI');

  -- a) Tek seferde büyük transfer
  if p_tutar >= esik and not exists (select 1 from oyun.masak where tur = 'buyuk_havale' and user_id = a and karsi_id = g and zaman > t - interval '24 hours') then
    perform oyun.masak_ekle('buyuk_havale', a, g, null, p_tutar,
      format('%s, %s adlı oyuncuya tek seferde %s ₺ gönderdi (%s, %s). Alıcı: %s.', oyun.kad(g), oyun.kad(a), oyun.tl(p_tutar), kanal, z, oyun.kad(a)));
  end if;

  -- b) 3 günden yeni hesaba yüklü para
  if p_tutar >= esik * 0.2 and exists (select 1 from oyun.profiller where id = a and olusturma > t - interval '72 hours')
     and not exists (select 1 from oyun.masak where tur = 'yeni_hesap_aktarim' and user_id = a and zaman > t - interval '24 hours') then
    perform oyun.masak_ekle('yeni_hesap_aktarim', a, g, null, p_tutar,
      format('%s, hesabı 3 günden yeni olan %s adlı oyuncuya %s ₺ gönderdi (%s, %s). Yedek hesap ya da para taşıma olabilir.', oyun.kad(g), oyun.kad(a), oyun.tl(p_tutar), kanal, z));
  end if;

  -- c) 24 saatte 4+ farklı kişiden para toplama
  select count(distinct x.gonderen), coalesce(sum(x.tutar), 0) into ng, top from (
    select bt.gonderen, bt.tutar from oyun.banka_transfer bt where bt.alici = a and bt.zaman > t - interval '24 hours'
    union all
    select sb.gonderen, sb.tutar from oyun.serbest_bagis_kayit sb where sb.alici_tur = 'oyuncu' and sb.alici_id = a::text and sb.zaman > t - interval '24 hours') x;
  if ng >= 4 and top >= esik * 0.8 and not exists (select 1 from oyun.masak where tur = 'para_toplama' and user_id = a and zaman > t - interval '24 hours') then
    perform oyun.masak_ekle('para_toplama', a, null, null, top,
      format('%s son 24 saatte %s farklı oyuncudan toplam %s ₺ aldı. Birden çok hesaptan para toplama (huni) olabilir.', oyun.kad(a), ng, oyun.tl(top)));
  end if;

  -- d) Aynı iki oyuncu arasında 7 günde sık / yüklü aktarım
  select count(*), coalesce(sum(x.tutar), 0) into n, top from (
    select bt.tutar from oyun.banka_transfer bt where bt.zaman > t - interval '7 days' and ((bt.gonderen = g and bt.alici = a) or (bt.gonderen = a and bt.alici = g))
    union all
    select sb.tutar from oyun.serbest_bagis_kayit sb where sb.alici_tur = 'oyuncu' and sb.zaman > t - interval '7 days'
      and ((sb.gonderen = g and sb.alici_id = a::text) or (sb.gonderen = a and sb.alici_id = g::text))) x;
  if ((n >= 5 and top >= esik * 0.2) or top >= esik * 3) and not exists (select 1 from oyun.masak where tur = 'sik_aktarim' and zaman > t - interval '7 days'
        and ((user_id = a and karsi_id = g) or (user_id = g and karsi_id = a))) then
    perform oyun.masak_ekle('sik_aktarim', a, g, null, top,
      format('%s ile %s arasında son 7 günde %s aktarım, toplam %s ₺ para el değiştirdi.', oyun.kad(g), oyun.kad(a), n, oyun.tl(top)));
  end if;

  -- e) Kredi borcu takipteyken parayı başkasına aktarma (alacaklıdan mal kaçırma)
  if p_tutar >= esik * 0.2
     and (exists (select 1 from oyun.krediler k where k.user_id = g and k.durum = 'takip')
          or exists (select 1 from oyun.oyb_kredi k where k.borclu = g and k.durum = 'takip'))
     and not exists (select 1 from oyun.masak where tur = 'takipte_aktarim' and user_id = a and karsi_id = g and zaman > t - interval '24 hours') then
    perform oyun.masak_ekle('takipte_aktarim', a, g, null, p_tutar,
      format('%s, kredi borcu takipteyken %s adlı oyuncuya %s ₺ gönderdi (%s, %s). Borçtan mal kaçırma olabilir; para şu an %s adlı oyuncuda.',
             oyun.kad(g), oyun.kad(a), oyun.tl(p_tutar), kanal, z, oyun.kad(a)));
  end if;

  -- f) Hesabı boşaltma: 24 saatte yüklü para gönderip elinde neredeyse hiç para bırakmama (hesap kapatma / ban öncesi kaçırma)
  select coalesce(sum(x.tutar), 0) into top from (
    select bt.tutar from oyun.banka_transfer bt where bt.gonderen = g and bt.zaman > t - interval '24 hours'
    union all
    select sb.tutar from oyun.serbest_bagis_kayit sb where sb.gonderen = g and sb.alici_tur = 'oyuncu' and sb.zaman > t - interval '24 hours') x;
  if top >= esik then
    kalan := coalesce((select para from oyun.cuzdan where user_id = g), 0) + coalesce((select vadesiz from oyun.banka_musteri where user_id = g), 0);
    if kalan < top * 0.1 and not exists (select 1 from oyun.masak where tur = 'hesap_bosaltma' and karsi_id = g and zaman > t - interval '48 hours') then
      perform oyun.masak_ekle('hesap_bosaltma', a, g, null, top,
        format('%s son 24 saatte başkalarına toplam %s ₺ gönderdi, hesabında yalnız %s ₺ kaldı. Son alıcı: %s (%s). Hesap kapatma ya da ceza öncesi para kaçırma olabilir.',
               oyun.kad(g), oyun.tl(top), oyun.tl(kalan), oyun.kad(a), z));
    end if;
  end if;
exception when others then
  raise warning 'masak_aktarim: %', sqlerrm;  -- denetim hatası para aktarımını asla durdurmaz
end $$;

create or replace function oyun.tg_masak_fast() returns trigger language plpgsql security definer set search_path to '' as $$
begin perform oyun.masak_aktarim(new.gonderen, new.alici, new.tutar, 'fast', new.zaman); return new; end $$;
do $$ begin
  if to_regclass('oyun.banka_fast') is not null then
    drop trigger if exists masak_aktarim on oyun.banka_fast;
    create trigger masak_aktarim after insert on oyun.banka_fast for each row execute function oyun.tg_masak_fast();
  end if;
end $$;

-- ---------------------------------------------------------------- Büyük bedelli devirler ve müzayede
create or replace function oyun.masak_devir(p_satici uuid, p_alici uuid, p_bedel numeric, p_ne text)
returns void language plpgsql security definer set search_path to '' as $$
declare t timestamptz := oyun.simdi(); esik numeric;
begin
  if p_satici is null or p_alici is null or p_satici = p_alici or coalesce(p_bedel, 0) <= 0 then return; end if;
  if not coalesce((select masak from oyun.guvenlik_ayar where id = 1), true) then return; end if;
  esik := coalesce((select masak_devir_esik from oyun.guvenlik_ayar where id = 1), 500000) * coalesce((select endeks from oyun.ulke where id = 1), 1);
  if p_bedel < esik then return; end if;
  if exists (select 1 from oyun.masak where tur = 'buyuk_devir' and user_id = p_satici and karsi_id = p_alici and zaman > t - interval '24 hours') then return; end if;
  perform oyun.masak_ekle('buyuk_devir', p_satici, p_alici, null, p_bedel,
    format('%s, %s adlı oyuncudan %s karşılığında %s ₺ aldı. Bedel gerçek değerin üstündeyse satış görünümlü para aktarımı olabilir.',
           oyun.kad(p_satici), oyun.kad(p_alici), p_ne, oyun.tl(p_bedel)));
exception when others then
  raise warning 'masak_devir: %', sqlerrm;
end $$;

create or replace function oyun.tg_masak_devir() returns trigger language plpgsql security definer set search_path to '' as $$
begin
  perform oyun.masak_devir(new.satici, new.alici, new.bedel,
    case new.tur when 'sirket' then 'şirket devri' when 'hisse' then 'şirket hissesi' when 'emlak' then 'emlak satışı' when 'mulk' then 'mülk satışı' else coalesce(new.tur, 'varlık') || ' devri' end);
  return new;
end $$;
do $$ begin
  if to_regclass('oyun.ticaret_devir_kayit') is not null then
    drop trigger if exists masak_buyuk_devir on oyun.ticaret_devir_kayit;
    create trigger masak_buyuk_devir after insert on oyun.ticaret_devir_kayit for each row execute function oyun.tg_masak_devir();
  end if;
end $$;

create or replace function oyun.tg_masak_ortak_devir() returns trigger language plpgsql security definer set search_path to '' as $$
begin
  if new.durum = 'kabul' and old.durum is distinct from 'kabul' then
    perform oyun.masak_devir(new.satici, new.alici, new.bedel, 'ortak şirket payı');
  end if;
  return new;
end $$;
do $$ begin
  if to_regclass('oyun.ortak_sirket_devir') is not null then
    drop trigger if exists masak_buyuk_devir on oyun.ortak_sirket_devir;
    create trigger masak_buyuk_devir after update of durum on oyun.ortak_sirket_devir for each row execute function oyun.tg_masak_ortak_devir();
  end if;
end $$;

create or replace function oyun.tg_masak_muzayede() returns trigger language plpgsql security definer set search_path to '' as $$
declare e numeric := coalesce((select endeks from oyun.ulke where id = 1), 1);
begin
  if new.satici is null or new.alici is null or new.satici = new.alici then return new; end if;
  if not coalesce((select masak from oyun.guvenlik_ayar where id = 1), true) then return new; end if;
  if new.fiyat >= 50000 * e and new.fiyat > 3 * greatest(coalesce(new.model_deger, 0), 1) then
    perform oyun.masak_ekle('muzayede_asiri', new.satici, new.alici, null, new.fiyat,
      format('%s, müzayedede tahmini değeri %s ₺ olan eseri %s adlı oyuncuya %s ₺''ye sattı (%s pey). Müzayede üzerinden para aktarımı olabilir.',
             oyun.kad(new.satici), oyun.tl(coalesce(new.model_deger, 0)), oyun.kad(new.alici), oyun.tl(new.fiyat), coalesce(new.pey_sayisi, 0)));
  end if;
  return new;
exception when others then
  raise warning 'masak_muzayede: %', sqlerrm; return new;
end $$;
do $$ begin
  if to_regclass('oyun.muzayede_satislar') is not null then
    drop trigger if exists masak_muzayede on oyun.muzayede_satislar;
    create trigger masak_muzayede after insert on oyun.muzayede_satislar for each row execute function oyun.tg_masak_muzayede();
  end if;
end $$;

-- ---------------------------------------------------------------- Kayıt görünümü (ortak)
create or replace function oyun.masak_json(m oyun.masak, p oyun.profiller, p_eski boolean default false)
returns jsonb language sql stable security definer set search_path to 'oyun','public','pg_temp' as $$
  select jsonb_build_object('id', m.id, 'tur', case when p_eski then oyun.masak_tur_eski(m.tur) else m.tur end, 'tur_ad', oyun.masak_tur_ad(m.tur),
    'kad', oyun.kad(m.user_id), 'karsi', oyun.kad(m.karsi_id),
    'parti', (select kisa from oyun.partiler where id = m.parti_id), 'tutar', m.tutar,
    'aciklama', case when m.oneri_veren is not null and m.durum = 'yeni'
                     then format('Önceki öneri — %s, %s ₺ el koyma önerdi: %s', oyun.kad(m.oneri_veren), oyun.tl(m.oneri_tutar), coalesce(m.oneri_not, '')) || E'\n' || coalesce(m.aciklama, '')
                     else m.aciklama end,
    'oneri', case when m.oneri_veren is not null then jsonb_build_object('veren', oyun.kad(m.oneri_veren), 'tutar', m.oneri_tutar,
                   'not', m.oneri_not, 'zaman', m.oneri_zaman, 'benim', m.oneri_veren = p.id) end,
    'zaman', m.zaman, 'durum', m.durum, 'karar_not', m.karar_not, 'karar_veren', oyun.kad(m.karar_veren), 'karar_zaman', m.karar_zaman, 'el_koyulan', m.el_koyulan,
    'para', (select para from oyun.cuzdan where user_id = m.user_id),
    'banka', (select vadesiz from oyun.banka_musteri where user_id = m.user_id),
    'karsi_para', (select para from oyun.cuzdan where user_id = m.karsi_id),
    'dondurulmus', m.user_id is not null and oyun.mod_kisit_aktif(m.user_id, 'mali'),
    'kapali', (select yasakli from oyun.profiller where id = m.user_id),
    'benimle_ilgili', (m.user_id = p.id or m.karsi_id = p.id),
    'bagli', (select jsonb_agg(oyun.kad(b)) from oyun.bagli_hesaplar(m.user_id) b),
    'son_gelirler', (select jsonb_agg(jsonb_build_object('tur', h.tur, 'tutar', h.tutar, 'aciklama', h.aciklama, 'zaman', h.zaman) order by h.zaman desc)
       from (select * from oyun.hesap_hareket where user_id = m.user_id and tutar > 0 order by zaman desc limit 8) h)) $$;
revoke all on function oyun.masak_json(oyun.masak, oyun.profiller, boolean) from public, anon, authenticated;

-- Eski uygulamanın listesi (imza aynı kalır)
create or replace function public.admin_masak(p_durum text default 'yeni')
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi');
begin
  return jsonb_build_object(
    'sayilar', (select jsonb_object_agg(durum, n) from (select durum, count(*) n from oyun.masak where (p.yonetici or user_id is distinct from p.id) group by durum) z),
    'ayar', (select row_to_json(a) from oyun.guvenlik_ayar a where id = 1),
    'kayitlar', coalesce((select jsonb_agg(oyun.masak_json(m, p, true) order by m.zaman desc)
      from (select * from oyun.masak where (p_durum is null or durum = p_durum) and (p.yonetici or masak.user_id is distinct from p.id) order by zaman desc limit 50) m), '[]'::jsonb));
end $function$;

-- Yeni liste: tür süzgeci, oyuncu arama, sayfalama
create or replace function public.masak_liste(p_durum text default 'yeni', p_tur text default null, p_ara text default null, p_offset integer default 0)
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi'); ara text := nullif(lower(btrim(coalesce(p_ara, ''))), '');
        off int := greatest(coalesce(p_offset, 0), 0); lim int := 30; v_toplam int; v_kayit jsonb; idler uuid[];
begin
  if ara is not null then
    select array_agg(id) into idler from (select id from oyun.profiller where lower(kad) like '%' || ara || '%' or lower(coalesce(ad_soyad, '')) like '%' || ara || '%' limit 200) z;
    idler := coalesce(idler, '{}');
  end if;
  select count(*) into v_toplam from oyun.masak k
   where (p_durum is null or k.durum = p_durum) and (p_tur is null or k.tur = p_tur)
     and (p.yonetici or k.user_id is distinct from p.id)
     and (ara is null or k.user_id = any(idler) or k.karsi_id = any(idler));
  select coalesce(jsonb_agg(oyun.masak_json(m, p, false) order by m.zaman desc, m.id desc), '[]'::jsonb) into v_kayit
    from (select * from oyun.masak k
           where (p_durum is null or k.durum = p_durum) and (p_tur is null or k.tur = p_tur)
             and (p.yonetici or k.user_id is distinct from p.id)
             and (ara is null or k.user_id = any(idler) or k.karsi_id = any(idler))
           order by k.zaman desc, k.id desc limit lim offset off) m;
  return jsonb_build_object(
    'yonetici', coalesce(p.yonetici, false),
    'toplam', v_toplam, 'offset', off, 'limit', lim,
    'sayilar', (select jsonb_object_agg(durum, n) from (select durum, count(*) n from oyun.masak where (p.yonetici or user_id is distinct from p.id) group by durum) z),
    'tur_sayilar', (select jsonb_object_agg(tur, n) from (select tur, count(*) n from oyun.masak
                      where (p_durum is null or durum = p_durum) and (p.yonetici or user_id is distinct from p.id) group by tur) z),
    'turler', (select jsonb_object_agg(k, oyun.masak_tur_ad(k)) from unnest(array['ani_servet','buyuk_havale','yeni_hesap_aktarim','para_toplama','sik_aktarim',
                 'takipte_aktarim','hesap_bosaltma','buyuk_devir','muzayede_asiri','tekrarlayan_ticaret','kredi_sermaye','parti_harcama','ihale_kayirma','davet_suistimal','elle']) k),
    'ayar', (select row_to_json(a) from oyun.guvenlik_ayar a where id = 1),
    'endeks', coalesce((select endeks from oyun.ulke where id = 1), 1),
    'mali_sinir', (select row_to_json(s) from oyun.mod_sinir(p.id, 'mali') s),
    'kayitlar', v_kayit);
end $function$;

-- ---------------------------------------------------------------- Karar: cüzdan yetmezse devlet bankası vadesiz hesabından da el konur
create or replace function public.admin_masak_karar(p_id bigint, p_karar text, p_tutar numeric default null, p_not text default null)
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi'); m oyun.masak; t timestamptz := oyun.simdi(); v_para numeric; v_al numeric := 0; v_bn numeric := 0;
        v_tutar numeric; v_not text := p_not; r record; bm oyun.banka_musteri; v_top numeric := 0;
begin
  select * into m from oyun.masak where id = p_id for update;
  if m.id is null then raise exception 'Kayıt bulunamadı.'; end if;
  if m.durum <> 'yeni' then raise exception 'Bu kayıt için zaten karar verildi.'; end if;
  if p_karar not in ('temiz','ihtar','el_koy') then raise exception 'Karar temiz, ihtar ya da el_koy olmalı.'; end if;
  if p_karar <> 'temiz' and char_length(coalesce(btrim(p_not), '')) < 10 then raise exception 'İhtar ve el koymada en az 10 karakterlik gerekçe yaz.'; end if;
  if not coalesce(p.yonetici, false) then
    if m.user_id = p.id then raise exception 'Çıkar çatışması: bu kayıt seninle ilgili; kararı başka bir MASAK görevlisi vermeli.'; end if;
    if m.karsi_id = p.id then raise exception 'Çıkar çatışması: bu işlemin karşı tarafı sensin; kararı başka bir MASAK görevlisi vermeli.'; end if;
  end if;
  if m.user_id is not null then
    if p_karar <> 'temiz' then perform oyun.korunan_hedef_ceza(p, m.user_id);
    else
      perform oyun.mod_koruma(p, m.user_id);
      if not coalesce(p.yonetici, false) and oyun.mod_cikar_catismasi(p.id, m.user_id) is not null then
        perform oyun.mod_devir_ac(p, 'masak', m.id::text, m.user_id, 'ekonomi', oyun.mod_cikar_catismasi(p.id, m.user_id));
        return public.admin_masak('yeni') || jsonb_build_object('cift_onay', 'Çıkar çatışması: "temiz" kararı tarafsız bir MASAK görevlisine devredildi.');
      end if;
    end if;
  end if;
  if p_karar = 'el_koy' then
    if m.user_id is null then raise exception 'Bu kayıtta el konulacak kişi yok.'; end if;
    if p_tutar is null or p_tutar <= 0 then raise exception 'El konulacak tutarı yaz.'; end if;
    v_tutar := round(p_tutar);
    if m.oneri_veren is not null and m.oneri_veren <> p.id then
      v_not := left(btrim(p_not), 150) || ' · Önceki öneri: ' || oyun.kad(m.oneri_veren) || ' — ' || left(coalesce(m.oneri_not, ''), 120);
    end if;
    select para into v_para from oyun.cuzdan where user_id = m.user_id for update;
    v_al := least(v_tutar, greatest(0, coalesce(v_para, 0)));
    if v_al > 0 then
      perform oyun.para_islem(m.user_id, -v_al, 'ceza', 'MASAK kararıyla el koyma: ' || left(p_not, 120), t);
    end if;
    if v_tutar - v_al > 0 and exists (select 1 from oyun.banka_musteri where user_id = m.user_id) then
      bm := oyun.vadesiz_isle(m.user_id, t);
      select vadesiz into bm.vadesiz from oyun.banka_musteri where user_id = m.user_id for update;
      v_bn := least(v_tutar - v_al, greatest(0, floor(coalesce(bm.vadesiz, 0))));
      if v_bn > 0 then
        update oyun.banka_musteri set vadesiz = vadesiz - v_bn where user_id = m.user_id;
        perform oyun.banka_kayit(m.user_id, 'vadesiz', -v_bn, 'MASAK kararıyla el koyma: ' || left(p_not, 120), t);
      end if;
    end if;
    v_top := v_al + v_bn;
    if v_top > 0 then
      update oyun.ulke set hazine = hazine + v_top / coalesce(oyun.pazar_tl_milyar(), 1000000) where id = 1;
    end if;
    perform oyun.bildir(m.user_id, format('MASAK incelemesi sonucunda %s ₺ paranıza el konuldu ve hazineye aktarıldı%s. Gerekçe: %s', oyun.tl(v_top),
      case when v_bn > 0 then format(' (%s ₺ cüzdandan, %s ₺ banka vadesiz hesabından)', oyun.tl(v_al), oyun.tl(v_bn)) else '' end, p_not), t);
    perform oyun.olay('adalet', format('MASAK, haksız kazanç incelemesi sonucunda %s''in %s ₺ parasına el koydu.', oyun.kad(m.user_id), oyun.tl(v_top)), null, null, t);
    if not coalesce(p.yonetici, false) then
      for r in select pr.id from oyun.profiller pr where pr.yonetici and not pr.yasakli limit 5 loop
        perform oyun.bildir(r.id, format('MASAK: %s, %s hakkında %s ₺ el koyma kararı verdi (#%s · %s). Gerekçe: %s',
          coalesce('Oyun Yöneticisi ' || oyun.mod_kod(p.id), p.kad), oyun.kad(m.user_id), oyun.tl(v_top), m.id, oyun.masak_tur_ad(m.tur), left(p_not, 160)), t);
      end loop;
    end if;
  elsif p_karar = 'ihtar' and m.user_id is not null then
    perform oyun.bildir(m.user_id, format('MASAK ihtarı: %s Tekrarlanırsa paranıza el konulabilir ve hesabınız kapatılabilir.', p_not), t);
  end if;
  update oyun.masak set durum = case p_karar when 'temiz' then 'temiz' when 'ihtar' then 'ihtar' else 'el_koyuldu' end,
    karar_veren = p.id, karar_not = v_not, karar_zaman = t, el_koyulan = nullif(v_top, 0), banka_el_koyulan = nullif(v_bn, 0) where id = m.id;
  perform oyun.mod_kisit_kaynak_kapat(p, 'masak', m.id::text, 'MASAK kararı: ' || p_karar);
  if m.oneri_veren is not null and m.oneri_veren <> p.id then
    perform oyun.bildir(m.oneri_veren, format('MASAK: #%s için el koyma önerin %s tarafından sonuçlandırıldı: %s.', m.id, coalesce('Oyun Yöneticisi ' || oyun.mod_kod(p.id), p.kad),
       case p_karar when 'el_koy' then 'el konuldu (' || oyun.tl(v_top) || ' ₺)' when 'ihtar' then 'ihtara çevrildi' else 'temiz bulundu' end), t);
  end if;
  perform oyun.mod_log(p, 'masak_' || p_karar, oyun.kad(m.user_id), format('#%s %s %s', m.id, m.tur, coalesce(v_not, '')));
  return public.admin_masak('yeni');
end $function$;

-- ---------------------------------------------------------------- Görevli kendi gördüğü şüpheli durum için dosya açar
create or replace function public.masak_dosya_ac(p_kad text, p_aciklama text, p_tutar numeric default null, p_karsi text default null)
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi'); h oyun.profiller := oyun.profil_bul(p_kad); k oyun.profiller; t timestamptz := oyun.simdi();
        g text := btrim(coalesce(p_aciklama, '')); v_id bigint; imza text;
begin
  if not coalesce(p.yonetici, false) then
    if h.id = p.id then raise exception 'Kendin hakkında dosya açamazsın.'; end if;
    perform oyun.mod_koruma(p, h.id);
    if (select count(*) from oyun.masak where acan = p.id and zaman > t - interval '24 hours') >= 40 then
      raise exception 'Bir günde en çok 40 dosya açabilirsin.';
    end if;
  end if;
  if char_length(g) < 15 or char_length(g) > 600 then raise exception 'Şüphe nedenini 15-600 karakterle yaz.'; end if;
  if p_tutar is not null and (p_tutar < 0 or p_tutar > 1e12) then raise exception 'Tutar geçersiz.'; end if;
  if nullif(btrim(coalesce(p_karsi, '')), '') is not null then
    k := oyun.profil_bul(p_karsi);
    if k.id = h.id then raise exception 'Karşı taraf aynı oyuncu olamaz.'; end if;
  end if;
  if exists (select 1 from oyun.masak where tur = 'elle' and user_id = h.id and durum = 'yeni') then
    raise exception '% hakkında zaten açık bir dosya var; önce onu sonuçlandır.', h.kad;
  end if;
  imza := case when coalesce(p.yonetici, false) then 'Kurucu' else coalesce('Oyun Yöneticisi ' || oyun.mod_kod(p.id), 'Görevli') end;
  insert into oyun.masak(tur, user_id, karsi_id, tutar, aciklama, zaman, acan)
    values ('elle', h.id, k.id, nullif(round(coalesce(p_tutar, 0)), 0), format('%s dosya açtı: %s', imza, g), t, p.id) returning id into v_id;
  perform oyun.mod_log(p, 'masak_dosya_ac', h.kad, format('#%s %s', v_id, left(g, 200)));
  return jsonb_build_object('tamam', true, 'id', v_id);
end $function$;

-- ---------------------------------------------------------------- Oyuncunun mali dosyası (para akış raporu)
create or replace function public.masak_mali_dosya(p_kad text, p_gun integer default 7)
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi'); h oyun.profiller := oyun.profil_bul(p_kad); t timestamptz := oyun.simdi();
        g int := greatest(1, least(30, coalesce(p_gun, 7))); t0 timestamptz;
begin
  if not coalesce(p.yonetici, false) then
    if h.id = p.id then raise exception 'Kendi mali dosyanı buradan açamazsın.'; end if;
    perform oyun.mod_koruma(p, h.id);
  end if;
  t0 := t - make_interval(days => g);
  return jsonb_build_object(
    'kad', h.kad, 'ad_soyad', h.ad_soyad, 'olusturma', h.olusturma, 'son_gorulme', h.son_gorulme, 'kapali', coalesce(h.yasakli, false),
    'parti', (select kisa from oyun.partiler where id = h.parti_id), 'gun', g,
    'cuzdan', coalesce((select para from oyun.cuzdan where user_id = h.id), 0),
    'banka_vadesiz', coalesce((select vadesiz from oyun.banka_musteri where user_id = h.id), 0),
    'banka_toplam', coalesce(oyun.mevduat_toplam(h.id), 0),
    'ozel_banka', coalesce((select sum(bakiye) from oyun.ib_vadesiz where user_id = h.id), 0),
    'kredi_borc', coalesce((select sum(kalan) from oyun.krediler where user_id = h.id and durum in ('aktif','takip')), 0)
                + coalesce((select sum(kalan) from oyun.oyb_kredi where borclu = h.id and durum in ('aktif','takip')), 0),
    'kredi_takip', exists (select 1 from oyun.krediler where user_id = h.id and durum = 'takip') or exists (select 1 from oyun.oyb_kredi where borclu = h.id and durum = 'takip'),
    'dondurulmus', oyun.mod_kisit_aktif(h.id, 'mali'),
    'sirketler', coalesce((select jsonb_agg(jsonb_build_object('ad', s.ad, 'sektor', s.sektor, 'kasa', s.kasa, 'sermaye', s.sermaye, 'kurulus', s.kurulus) order by s.kasa desc nulls last)
       from (select * from oyun.sirketler where coalesce(aktif, true) and h.id in (kurucu, yonetici) order by kasa desc nulls last limit 12) s), '[]'::jsonb),
    'toplam', (select jsonb_build_object('giris', coalesce(sum(tutar) filter (where tutar > 0), 0), 'cikis', coalesce(-sum(tutar) filter (where tutar < 0), 0), 'adet', count(*))
       from oyun.hesap_hareket where user_id = h.id and zaman > t0),
    'kalemler', coalesce((select jsonb_agg(jsonb_build_object('tur', z.tur, 'giris', z.giris, 'cikis', z.cikis, 'adet', z.n) order by greatest(z.giris, z.cikis) desc)
       from (select tur, coalesce(sum(tutar) filter (where tutar > 0), 0) giris, coalesce(-sum(tutar) filter (where tutar < 0), 0) cikis, count(*) n
               from oyun.hesap_hareket where user_id = h.id and zaman > t0 group by tur order by greatest(coalesce(sum(tutar) filter (where tutar > 0), 0), coalesce(-sum(tutar) filter (where tutar < 0), 0)) desc limit 15) z), '[]'::jsonb),
    'karsi_taraflar', coalesce((select jsonb_agg(jsonb_build_object('kad', oyun.kad(z.k), 'gonderdi', z.gonderdi, 'aldi', z.aldi, 'adet', z.n,
                                   'bagli', exists (select 1 from oyun.bagli_hesaplar(h.id) b where b = z.k),
                                   'yeni', (select olusturma > t - interval '72 hours' from oyun.profiller where id = z.k)) order by z.gonderdi + z.aldi desc)
       from (select x.k, sum(x.gonderdi) gonderdi, sum(x.aldi) aldi, count(*) n from (
               select bt.alici k, bt.tutar gonderdi, 0::numeric aldi from oyun.banka_transfer bt where bt.gonderen = h.id and bt.zaman > t0
               union all select bt.gonderen, 0, bt.tutar from oyun.banka_transfer bt where bt.alici = h.id and bt.zaman > t0
               union all select sb.alici_id::uuid, sb.tutar, 0 from oyun.serbest_bagis_kayit sb
                          where sb.gonderen = h.id and sb.alici_tur = 'oyuncu' and sb.zaman > t0 and sb.alici_id ~ '^[0-9a-f]{8}-[0-9a-f-]{27}$'
               union all select sb.gonderen, 0, sb.tutar from oyun.serbest_bagis_kayit sb
                          where sb.alici_tur = 'oyuncu' and sb.alici_id = h.id::text and sb.zaman > t0) x
              group by x.k order by sum(x.gonderdi) + sum(x.aldi) desc limit 15) z), '[]'::jsonb),
    'buyuk_hareketler', coalesce((select jsonb_agg(jsonb_build_object('tur', x.tur, 'tutar', x.tutar, 'aciklama', x.aciklama, 'zaman', x.zaman) order by x.zaman desc)
       from (select * from oyun.hesap_hareket where user_id = h.id and zaman > t0 and abs(tutar) >= 10000 order by abs(tutar) desc limit 25) x), '[]'::jsonb),
    'bagli', coalesce((select jsonb_agg(jsonb_build_object('kad', pr.kad, 'kapali', pr.yasakli, 'olusturma', pr.olusturma))
       from oyun.bagli_hesaplar(h.id) b join oyun.profiller pr on pr.id = b), '[]'::jsonb),
    'masak', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'tur_ad', oyun.masak_tur_ad(x.tur), 'tutar', x.tutar, 'aciklama', x.aciklama, 'durum', x.durum,
                         'zaman', x.zaman, 'el_koyulan', x.el_koyulan, 'taraf', case when x.user_id = h.id then 'kayit' else 'karsi' end) order by x.zaman desc)
       from (select * from oyun.masak where user_id = h.id or karsi_id = h.id order by zaman desc limit 15) x), '[]'::jsonb));
end $function$;

-- ---------------------------------------------------------------- Eşik ayarları (yalnız kurucu)
create or replace function public.masak_ayar_kaydet(p_servet numeric default null, p_havale numeric default null, p_devir numeric default null, p_parti numeric default null)
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yonetici_zorunlu(); x numeric;
begin
  foreach x in array array[p_servet, p_havale, p_devir, p_parti] loop
    if x is not null and (x < 10000 or x > 1e9) then raise exception 'Eşikler 10.000 ₺ ile 1.000.000.000 ₺ arasında olmalı.'; end if;
  end loop;
  update oyun.guvenlik_ayar set
    masak_servet_esik = coalesce(round(p_servet), masak_servet_esik),
    masak_havale_esik = coalesce(round(p_havale), masak_havale_esik),
    masak_devir_esik  = coalesce(round(p_devir),  masak_devir_esik),
    parti_masak_esik  = coalesce(round(p_parti),  parti_masak_esik) where id = 1;
  perform oyun.mod_log(p, 'masak_ayar', 'MASAK eşikleri', format('servet %s · havale %s · devir %s · parti %s', coalesce(p_servet::text, '-'), coalesce(p_havale::text, '-'), coalesce(p_devir::text, '-'), coalesce(p_parti::text, '-')));
  return (select to_jsonb(a) from oyun.guvenlik_ayar a where id = 1);
end $function$;

-- ---------------------------------------------------------------- İzinler (159_rpc_yuzey.sql listesinde de var)
do $$
declare f text;
begin
  foreach f in array array['public.masak_liste(text,text,text,integer)', 'public.masak_dosya_ac(text,text,numeric,text)',
                           'public.masak_mali_dosya(text,integer)', 'public.masak_ayar_kaydet(numeric,numeric,numeric,numeric)'] loop
    execute format('revoke all on function %s from public, anon', f);
    execute format('grant execute on function %s to authenticated', f);
  end loop;
end $$;
