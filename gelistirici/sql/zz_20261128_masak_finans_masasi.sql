-- 28.11.2026 — MASAK: kurucudaki MASAK görünümü ve karar yetkisi Finans Masası'na (yetki: ekonomi);
-- büyük para transferleri ve şüpheli aktarım örüntüleri otomatik MASAK kaydı olur.
-- Oyuncu verisi değiştirilmez; yalnız fonksiyon/tetikleyici/izin listesi genişler.

-- 1) Ayar ve izin listesi (yalnız genişler)
alter table oyun.guvenlik_ayar add column if not exists masak_havale_esik numeric not null default 250000;
alter table oyun.masak drop constraint if exists masak_tur_check;
alter table oyun.masak add constraint masak_tur_check check (tur = any (array[
  'ani_servet','tekrarlayan_ticaret','parti_harcama','ihale_kayirma','kredi_sermaye','davet_suistimal',
  'buyuk_havale','yeni_hesap_aktarim','para_toplama','sik_aktarim']));
create index if not exists serbest_bagis_alici_idx on oyun.serbest_bagis_kayit (alici_id, zaman desc) where alici_tur = 'oyuncu';
create index if not exists masak_karsi on oyun.masak (karsi_id, tur, zaman desc);

-- 2) Etiketler (uygulama güncellemesi beklemeden ekranda Türkçe görünsün)
create or replace function oyun.masak_tur_ad(p text) returns text language sql immutable set search_path to '' as $$
  select case p when 'buyuk_havale' then 'Büyük para transferi'
                when 'yeni_hesap_aktarim' then 'Yeni hesaba yüklü para'
                when 'para_toplama' then 'Çok kişiden para toplama'
                when 'sik_aktarim' then 'Sık tekrarlanan aktarım'
                else p end $$;

-- 3) Aktarım denetimi: havale, hediye, oyuncu bankası havalesi
create or replace function oyun.masak_aktarim(g uuid, a uuid, p_tutar numeric, p_kanal text, p_zaman timestamptz default null)
returns void language plpgsql security definer set search_path to '' as $$
declare t timestamptz := oyun.simdi(); e numeric; esik numeric; kanal text; z text; n int; top numeric; ng int;
begin
  if g is null or a is null or g = a or coalesce(p_tutar, 0) <= 0 then return; end if;
  if not coalesce((select masak from oyun.guvenlik_ayar where id = 1), true) then return; end if;
  if exists (select 1 from oyun.profiller where id = g and yonetici) then return; end if;  -- kurucu ödemeleri
  e := coalesce((select endeks from oyun.ulke where id = 1), 1);
  esik := coalesce((select masak_havale_esik from oyun.guvenlik_ayar where id = 1), 250000) * e;
  kanal := case p_kanal when 'havale' then 'banka havalesi' when 'hediye' then 'hediye' when 'oyb' then 'oyuncu bankası havalesi' else p_kanal end;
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
exception when others then
  raise warning 'masak_aktarim: %', sqlerrm;  -- denetim hatası para aktarımını asla durdurmaz
end $$;

create or replace function oyun.tg_masak_banka_transfer() returns trigger language plpgsql security definer set search_path to '' as $$
begin perform oyun.masak_aktarim(new.gonderen, new.alici, new.tutar, 'havale', new.zaman); return new; end $$;
drop trigger if exists masak_aktarim on oyun.banka_transfer;
create trigger masak_aktarim after insert on oyun.banka_transfer for each row execute function oyun.tg_masak_banka_transfer();

create or replace function oyun.tg_masak_hediye() returns trigger language plpgsql security definer set search_path to '' as $$
declare a uuid;
begin
  if new.alici_tur <> 'oyuncu' then return new; end if;
  begin a := new.alici_id::uuid; exception when others then return new; end;
  perform oyun.masak_aktarim(new.gonderen, a, new.tutar, 'hediye', new.zaman); return new;
end $$;
drop trigger if exists masak_aktarim on oyun.serbest_bagis_kayit;
create trigger masak_aktarim after insert on oyun.serbest_bagis_kayit for each row execute function oyun.tg_masak_hediye();

create or replace function oyun.tg_masak_oyb() returns trigger language plpgsql security definer set search_path to '' as $$
declare g uuid;
begin
  if new.tutar <= 0 or new.aciklama not like 'Gelen havale: %' then return new; end if;
  select id into g from oyun.profiller where lower(kad) = lower(btrim(substr(new.aciklama, 15))) limit 1;
  perform oyun.masak_aktarim(g, new.user_id, new.tutar, 'oyb', new.zaman); return new;
end $$;
drop trigger if exists masak_aktarim on oyun.ib_hareket;
create trigger masak_aktarim after insert on oyun.ib_hareket for each row execute function oyun.tg_masak_oyb();

-- 4) MASAK listesi: Finans Masası kurucunun gördüğü her şeyi görür (yalnız kendisiyle ilgili kayıt gizli)
create or replace function public.admin_masak(p_durum text default 'yeni')
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi');
begin
  return jsonb_build_object(
    'sayilar', (select jsonb_object_agg(durum, n) from (select durum, count(*) n from oyun.masak where (p.yonetici or user_id is distinct from p.id) group by durum) z),
    'ayar', (select row_to_json(a) from oyun.guvenlik_ayar a where id = 1),
    'kayitlar', coalesce((select jsonb_agg(jsonb_build_object('id', m.id, 'tur', oyun.masak_tur_ad(m.tur), 'tur_kod', m.tur, 'kad', oyun.kad(m.user_id), 'karsi', oyun.kad(m.karsi_id),
        'parti', (select kisa from oyun.partiler where id = m.parti_id), 'tutar', m.tutar, 'aciklama', case when m.oneri_veren is not null and m.durum = 'yeni'
                       then format('Önceki öneri — %s, %s ₺ el koyma önerdi: %s', oyun.kad(m.oneri_veren), oyun.tl(m.oneri_tutar), coalesce(m.oneri_not, ''))
                            || E'\n' || coalesce(m.aciklama, '')
                       else m.aciklama end,
        'oneri', case when m.oneri_veren is not null then jsonb_build_object('veren', oyun.kad(m.oneri_veren), 'tutar', m.oneri_tutar,
                       'not', m.oneri_not, 'zaman', m.oneri_zaman, 'benim', m.oneri_veren = p.id) end,
        'zaman', m.zaman,
        'durum', m.durum, 'karar_not', m.karar_not, 'karar_veren', oyun.kad(m.karar_veren), 'el_koyulan', m.el_koyulan,
        'para', (select para from oyun.cuzdan where user_id = m.user_id),
        'karsi_para', (select para from oyun.cuzdan where user_id = m.karsi_id),
        'bagli', (select jsonb_agg(oyun.kad(b)) from oyun.bagli_hesaplar(m.user_id) b),
        'son_gelirler', (select jsonb_agg(jsonb_build_object('tur', h.tur, 'tutar', h.tutar, 'aciklama', h.aciklama, 'zaman', h.zaman) order by h.zaman desc)
           from (select * from oyun.hesap_hareket where user_id = m.user_id and tutar > 0 order by zaman desc limit 8) h)) order by m.zaman desc)
      from (select * from oyun.masak where (p_durum is null or durum = p_durum) and (p.yonetici or masak.user_id is distinct from p.id) order by zaman desc limit 50) m), '[]'::jsonb));
end $function$;

-- 5) Karar: Finans Masası kurucu gibi tek imzayla temiz / ihtar / el koy
create or replace function public.admin_masak_karar(p_id bigint, p_karar text, p_tutar numeric default null, p_not text default null)
returns jsonb language plpgsql security definer set search_path to 'oyun','public','pg_temp' as $function$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi'); m oyun.masak; t timestamptz := oyun.simdi(); v_para numeric; v_al numeric := 0;
        v_tutar numeric; v_not text := p_not; r record;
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
      update oyun.ulke set hazine = hazine + v_al / coalesce(oyun.pazar_tl_milyar(), 1000000) where id = 1;
    end if;
    perform oyun.bildir(m.user_id, format('MASAK incelemesi sonucunda %s ₺ paranıza el konuldu ve hazineye aktarıldı. Gerekçe: %s', oyun.tl(v_al), p_not), t);
    perform oyun.olay('adalet', format('MASAK, haksız kazanç incelemesi sonucunda %s''in %s ₺ parasına el koydu.', oyun.kad(m.user_id), oyun.tl(v_al)), null, null, t);
    if not coalesce(p.yonetici, false) then
      for r in select pr.id from oyun.profiller pr where pr.yonetici and not pr.yasakli limit 5 loop
        perform oyun.bildir(r.id, format('MASAK: %s, %s hakkında %s ₺ el koyma kararı verdi (#%s · %s). Gerekçe: %s',
          coalesce('Oyun Yöneticisi ' || oyun.mod_kod(p.id), p.kad), oyun.kad(m.user_id), oyun.tl(v_al), m.id, oyun.masak_tur_ad(m.tur), left(p_not, 160)), t);
      end loop;
    end if;
  elsif p_karar = 'ihtar' and m.user_id is not null then
    perform oyun.bildir(m.user_id, format('MASAK ihtarı: %s Tekrarlanırsa paranıza el konulabilir ve hesabınız kapatılabilir.', p_not), t);
  end if;
  update oyun.masak set durum = case p_karar when 'temiz' then 'temiz' when 'ihtar' then 'ihtar' else 'el_koyuldu' end,
    karar_veren = p.id, karar_not = v_not, karar_zaman = t, el_koyulan = nullif(v_al, 0) where id = m.id;
  perform oyun.mod_kisit_kaynak_kapat(p, 'masak', m.id::text, 'MASAK kararı: ' || p_karar);
  if m.oneri_veren is not null and m.oneri_veren <> p.id then
    perform oyun.bildir(m.oneri_veren, format('MASAK: #%s için el koyma önerin %s tarafından sonuçlandırıldı: %s.', m.id, coalesce('Oyun Yöneticisi ' || oyun.mod_kod(p.id), p.kad),
       case p_karar when 'el_koy' then 'el konuldu (' || oyun.tl(v_al) || ' ₺)' when 'ihtar' then 'ihtara çevrildi' else 'temiz bulundu' end), t);
  end if;
  perform oyun.mod_log(p, 'masak_' || p_karar, oyun.kad(m.user_id), format('#%s %s %s', m.id, m.tur, coalesce(v_not, '')));
  return public.admin_masak('yeni');
end $function$;

-- 6) Kuyruk sayaçları aynı görünürlüğe çekilir; transfer kayıtları Finans Masası'na açılır (tekrar çalıştırılabilir)
do $$
declare d text;
begin
  if to_regprocedure('public.mod_merkez()') is not null then
    d := pg_get_functiondef('public.mod_merkez()'::regprocedure);
    execute replace(d, '(p.yonetici or masak.user_id is null or not exists (select 1 from oyun.moderatorler mm_gizle2 where mm_gizle2.user_id = masak.user_id))', '(p.yonetici or masak.user_id is distinct from p.id)');
  end if;
  if to_regprocedure('oyun.mod_kuyruk_en_eski(text)') is not null then
    d := pg_get_functiondef('oyun.mod_kuyruk_en_eski(text)'::regprocedure);
    execute replace(d, '(k.user_id is null or not exists (select 1 from oyun.moderatorler mm where mm.user_id = k.user_id))', '(k.user_id is distinct from auth.uid())');
  end if;
  if to_regprocedure('public.admin_transferler(integer,text,numeric)') is not null then
    d := pg_get_functiondef('public.admin_transferler(integer,text,numeric)'::regprocedure);
    execute replace(d, 'oyun.yonetici_zorunlu()', 'oyun.yetki_zorunlu(''ekonomi'')');
  end if;
  if to_regprocedure('public.admin_transferler_sayfa(integer,integer,text,numeric)') is not null then
    d := pg_get_functiondef('public.admin_transferler_sayfa(integer,integer,text,numeric)'::regprocedure);
    execute replace(d, 'oyun.yonetici_zorunlu()', 'oyun.yetki_zorunlu(''ekonomi'')');
  end if;
end $$;

-- 7) Geriye dönük: son 72 saatin aktarımları bir kez taranır (tekrar kayıt açılmaz)
do $$
declare r record;
begin
  for r in select x.* from (
      select gonderen g, alici a, tutar, 'havale' k, zaman from oyun.banka_transfer where zaman > oyun.simdi() - interval '72 hours'
      union all
      select gonderen, alici_id::uuid, tutar, 'hediye', zaman from oyun.serbest_bagis_kayit
       where alici_tur = 'oyuncu' and zaman > oyun.simdi() - interval '72 hours' and alici_id ~ '^[0-9a-f-]{36}$') x order by x.zaman loop
    perform oyun.masak_aktarim(r.g, r.a, r.tutar, r.k, r.zaman);
  end loop;
end $$;
