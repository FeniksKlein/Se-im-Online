-- 01.12.2026 — BAŞ MODERATÖR kademesi
-- Ercan: "Benim altım, moderatörlerin üstü bir baş moderatör olsun. 3 masanın yapabileceği işleri kendi başına
--         yapabilsin; bana yardımcı, ikame; diğer modları da çekip çevirme, gerektiğinde onlara masalarındaki
--         konularda destek olabilme yetkilerini tanımla."
--
-- Rütbe 'bas' (moderatorler.rutbe). Kurucu Ekip yönetiminden atar; en çok 2 kişi.
-- Baş moderatör:
--   * Üç masanın (İçerik, Oyuncu, Finans/MASAK) bütün yetkilerine sahiptir; kuyrukların hepsi ona açılır.
--   * Yaptırımları tek imzayla uygular: süreli ya da kalıcı engel, 30 güne kadar susturma / dondurma / seçim kısıtı
--     (ikinci imza gerekmez; günlük tek imza sınırı uygulanmaz).
--   * Moderatörlerin koyduğu yaptırımları (iki imzalı engeller dahil) kaldırabilir, MASAK kararlarını geri alabilir.
--   * "Yöneticiye ilet" (eskalasyon) taleplerine kurucunun yerine karar verebilir.
--   * Ekibi yönetir: moderatörün masasını ve yedek masasını değiştirir, masaya / kişiye / herkese talimat gönderir,
--     bütün moderatörlerin işlem günlüğünü görür.
-- Yalnız kurucuda kalanlar: moderatör atama / çıkarma, rütbe ve yetki değiştirme, hesap kapatma (görevlerin düşmesi),
--   kurucunun koyduğu yaptırımı kaldırma, kurucuya işlem, kurucunun günlüğü, kurucuya yazılan talepler.
-- Baş moderatörün koyduğu yaptırımı sıradan moderatör kaldıramaz (yalnız baş moderatör ya da kurucu).
-- Çıkar çatışması kuralları (aynı cihaz, aralarında dava, ortak şirket) baş moderatöre de uygulanır.
-- Oyunculara giden yazılarda yine "Oyun Yöneticisi G-xx" görünür; baş moderatör olduğu oyunculara açıklanmaz.
-- Tekrar çalıştırılabilir; oyuncu verisini değiştirmez.

-- 1) Rütbe listesi genişler (yalnız genişletme)
alter table oyun.moderatorler drop constraint if exists moderatorler_rutbe_kontrol;
alter table oyun.moderatorler add constraint moderatorler_rutbe_kontrol
  check (rutbe = any (array['moderator'::text, 'kidemli'::text, 'sorumlu'::text, 'bas'::text]));

-- 2) Yardımcılar
create or replace function oyun.bas_mod(u uuid)
returns boolean language sql stable set search_path to '' as $$
  select coalesce(u is not null and exists (
    select 1 from oyun.moderatorler m join oyun.profiller p on p.id = m.user_id
     where m.user_id = u and m.rutbe = 'bas' and not coalesce(p.yasakli, false) and not coalesce(p.yonetici, false)), false)
$$;

create or replace function oyun.bas_mod_yetkiler()
returns text[] language sql immutable set search_path to '' as $$
  select array(select distinct x from oyun.mod_birim_tanim() b, unnest(b.yetkiler) x order by 1)
$$;

create or replace function oyun.bas_zorunlu()
returns oyun.profiller language plpgsql stable set search_path to '' as $$
declare p oyun.profiller;
begin
  select * into p from oyun.profiller where id = auth.uid();
  if p.id is null or coalesce(p.yasakli, false) then raise exception 'Bu ekran yalnız oyun yönetimi içindir.'; end if;
  if coalesce(p.yonetici, false) then return p; end if;
  if oyun.bas_mod(p.id) and exists (select 1 from oyun.moderatorler m where m.user_id = p.id and m.sozlesme_at is not null) then return p; end if;
  raise exception 'Bu işlem yalnız kurucu ve baş moderatör içindir.';
end $$;

-- 3) Yetkiler: baş moderatöre üç masanın bütün yetkileri (yetkili / yetki_zorunlu / mod_etkin_yetkiler / pano_mod_mu buradan okur)
create or replace function oyun.mod_yedek_yetkiler(u uuid)
returns text[] language sql stable set search_path to '' as $$
  select case when oyun.bas_mod(u) then oyun.bas_mod_yetkiler()
         else coalesce((select array(select x from unnest(b.yetkiler) x where x not in ('ekonomi', 'mali_dondur'))
                          from oyun.mod_birim_tanim() b
                         where b.kod = oyun.mod_yedek_birim(u) and oyun.mod_yedek_acik(b.kod)), '{}'::text[]) end
$$;

create or replace function oyun.yetkilerim(u uuid)
returns jsonb language sql stable set search_path to 'oyun', 'public', 'extensions', 'pg_temp' as $$
  select jsonb_build_object(
    'yonetici', coalesce(p.yonetici, false),
    'moderator', m.user_id is not null,
    'bas', oyun.bas_mod(p.id),
    'liste', case when p.yonetici then (select jsonb_agg(kod order by sira) from oyun.mod_yetki_tanim())
                  else case when m.user_id is null then '[]'::jsonb else to_jsonb(oyun.mod_etkin_yetkiler(m.user_id)) end end)
  from oyun.profiller p left join oyun.moderatorler m on m.user_id = p.id where p.id = u
$$;

-- 4) Süre sınırları: baş moderatörde tek imza = ikinci imza sınırı (engelde kalıcı dahil)
select oyun.fn_yama('oyun.mod_sinir(uuid,text)'::regprocedure, '/* bas_mod */', array[
$a$  if not var then tek := 0; cift := 0; return; end if;$a$,
$b$  if not var then tek := 0; cift := 0; return; end if;
  /* bas_mod */ if oyun.bas_mod(u) then
    select max(x.cift_saat) into tek from oyun.mod_yaptirim_sinir() x where x.kod = p_kod;
    tek := coalesce(tek, 720); cift := tek; return;
  end if;$b$]);

-- 5) Engel: baş moderatör tek imzayla süreli/kalıcı engel; hesap kapatma kurucuda
select oyun.fn_yama('public.yk_engelle(text,numeric,text,boolean)'::regprocedure, '/* bas_mod */', array[
$a$  /* masa_sinir */ if not yon then
    if p_hesabi_kapat then$a$,
$b$  /* bas_mod */ if not yon and oyun.bas_mod(p.id) then
    if p_hesabi_kapat then
      raise exception 'Hesap kapatma (görevlerin düşmesi, mesajların gizlenmesi) yalnız kurucunun kararıdır. Baş moderatör süreli ya da kalıcı engel uygulayabilir.';
    end if;
    if x.id is null and char_length(coalesce(neden, '')) < 10 then raise exception 'Engel için en az 10 karakterlik gerekçe yaz (oyuncu görür).'; end if;
  end if;
  /* masa_sinir */ if not yon and not oyun.bas_mod(p.id) then
    if p_hesabi_kapat then$b$,
$a$coalesce(x.talep_eden, p.id), case when x.id is not null then p.id end);$a$,
$b$coalesce(x.talep_eden, p.id), case when x.id is not null or oyun.bas_mod(p.id) then p.id end);$b$,
$a$else 'tek imza, 24 saat inceleme' end$a$,
$b$when oyun.bas_mod(p.id) then 'baş moderatör kararı, tek imza' else 'tek imza, 24 saat inceleme' end$b$]);

-- 6) Susturma: baş moderatör 30 güne kadar tek imzayla
select oyun.fn_yama('public.yk_sustur(text,numeric,text)'::regprocedure, '/* bas_mod */', array[
$a$    /* masa_sinir */ if not yon then
      select * into s from oyun.mod_sinir(p.id, 'sustur');$a$,
$b$    /* masa_sinir */ if not yon and not oyun.bas_mod(p.id) /* bas_mod */ then
      select * into s from oyun.mod_sinir(p.id, 'sustur');$b$,
$a$coalesce(x.talep_eden, p.id), case when x.id is not null then p.id end);$a$,
$b$coalesce(x.talep_eden, p.id), case when x.id is not null or oyun.bas_mod(p.id) then p.id end);$b$]);

-- 7) Mali dondurma / seçim kısıtı: baş moderatör tek imzayla (seçim kısıtında kanıt yine zorunlu)
select oyun.fn_yama('public.mod_kisit_uygula(text,text,numeric,text,text)'::regprocedure, '/* bas_mod */', array[
$a$  if yon then
    if p_saat > 87600 then raise exception 'Süre çok uzun.'; end if;
  else$a$,
$b$  if yon or oyun.bas_mod(p.id) /* bas_mod */ then
    if not yon and p_kod = 'secim' and (k is null or char_length(k) < 10) then
      raise exception 'Seçim kısıtında kanıt zorunlu (en az 10 karakter): hangi hesaplar, hangi işaret?';
    end if;
    if p_saat > 87600 then raise exception 'Süre çok uzun.'; end if;
  else$b$,
$a$v_id := oyun.mod_kisit_yaz(p, h.id, p_kod, v_bitis, g, k, 'dogrudan', null);$a$,
$b$v_id := oyun.mod_kisit_yaz(p, h.id, p_kod, v_bitis, g, k, 'dogrudan', null, null, case when oyun.bas_mod(p.id) then p.id end);$b$]);

select oyun.fn_yama('public.mod_kisit_uzat(bigint,numeric,text)'::regprocedure, '/* bas_mod */', array[
$a$  if yon then
    if p_saat > 87600 then raise exception 'Süre çok uzun.'; end if;
  else
    if k.veren = p.id$a$,
$b$  if yon or oyun.bas_mod(p.id) /* bas_mod */ then
    if not yon then
      if k.veren_yonetici then raise exception 'Kurucunun koyduğu kısıtı yalnız kurucu değiştirir.'; end if;
      perform oyun.korunan_hedef_ceza(p, k.hedef);
    end if;
    if p_saat > 87600 then raise exception 'Süre çok uzun.'; end if;
  else
    if k.veren = p.id$b$]);

-- 8) Kaldırma: baş moderatör moderatörlerin yaptırımlarını kaldırır; baş moderatörün yaptırımını sıradan moderatör kaldıramaz
create or replace function oyun.mod_kaldirma_izni(p oyun.profiller, h oyun.profiller, p_kod text)
returns void language plpgsql stable set search_path to '' as $$
declare k oyun.mod_kisit; b timestamptz := case p_kod when 'engel' then h.engel_bitis when 'sustur' then h.susturma_bitis end;
begin
  if coalesce(p.yonetici, false) then return; end if;
  select * into k from oyun.mod_kisit x
   where x.hedef = h.id and x.kod = p_kod and x.kalkis is null and x.bitis is not distinct from b
   order by x.id desc limit 1;
  if k.id is null then
    if p_kod = 'engel' then
      raise exception 'Bu engeli kurucu koydu; yalnız kurucu kaldırabilir. Gerekirse "Yöneticiye ilet" kullan.';
    end if;
    return;
  end if;
  if k.veren_yonetici then
    raise exception 'Bu yaptırımı kurucu koydu ya da onayladı; yalnız kurucu kaldırabilir. Gerekirse "Yöneticiye ilet" kullan.';
  end if;
  /* bas_mod */ if oyun.bas_mod(p.id) then return; end if;
  if oyun.bas_mod(k.veren) or (k.onaylayan is not null and oyun.bas_mod(k.onaylayan)) then
    raise exception 'Bu yaptırımı baş moderatör uyguladı; yalnız baş moderatör ya da kurucu kaldırabilir. Gerekirse "Yöneticiye ilet" kullan.';
  end if;
  if p_kod = 'engel' and k.onaylayan is not null then
    raise exception 'Bu engel iki imzayla uygulandı; yalnız kurucu ya da baş moderatör kaldırabilir. Gerekirse "Yöneticiye ilet" kullan.';
  end if;
end $$;

select oyun.fn_yama('public.mod_kisit_kaldir(bigint,text)'::regprocedure, '/* bas_mod */', array[
$a$    if k.veren_yonetici then raise exception 'Bu kısıtı kurucu koydu ya da onayladı; yalnız kurucu kaldırabilir.'; end if;$a$,
$b$    if k.veren_yonetici then raise exception 'Bu kısıtı kurucu koydu ya da onayladı; yalnız kurucu kaldırabilir.'; end if;
    /* bas_mod */ if not oyun.bas_mod(p.id) and (oyun.bas_mod(k.veren) or (k.onaylayan is not null and oyun.bas_mod(k.onaylayan))) then
      raise exception 'Bu kısıtı baş moderatör koydu; yalnız baş moderatör ya da kurucu kaldırabilir.';
    end if;$b$]);

-- 9) MASAK: baş moderatör başka moderatörün kararını geri alabilir / iade edebilir (kurucunun kararı hariç)
create or replace function oyun.masak_geri_al_yetki(p oyun.profiller, m oyun.masak)
returns void language plpgsql set search_path to 'oyun', 'public', 'pg_temp' as $$
declare t timestamptz := oyun.simdi();
begin
  if coalesce(p.yonetici, false) then return; end if;
  if m.user_id = p.id or m.karsi_id = p.id then raise exception 'Çıkar çatışması: bu dosya seninle ilgili; işlem yapamazsın.'; end if;
  if m.karar_veren is distinct from p.id then
    /* bas_mod */ if oyun.bas_mod(p.id) then
      if coalesce((select pr.yonetici from oyun.profiller pr where pr.id = m.karar_veren), false) then
        raise exception 'Bu kararı kurucu verdi; değişiklik için kurucuya yaz.';
      end if;
    else
      raise exception 'Yalnız kendi verdiğin kararı geri alabilir ya da iade edebilirsin. Bu kararı % verdi; değişiklik için baş moderatöre ya da kurucuya yaz.', coalesce('Oyun Yöneticisi ' || oyun.mod_kod(m.karar_veren), oyun.kad(m.karar_veren), 'başka biri');
    end if;
  end if;
  if (select count(*) from oyun.masak_gecmis g where g.yapan = p.id and (g.islem like 'karar_%' or g.islem in ('geri_al', 'iade')) and g.zaman > t - interval '60 seconds') >= 6 then
    raise exception 'Çok hızlı işlem yapıyorsun. Dakikada en çok 6 MASAK işlemi.';
  end if;
end $$;

-- 10) "Yöneticiye ilet" talepleri: baş moderatör de karar verir; kimse kendisiyle ilgili talebe karar veremez
create or replace function oyun.mod_talep_karar_yetkili(u uuid, p_tur text)
returns boolean language sql stable set search_path to '' as $$
  select case p_tur when 'engel' then oyun.yetkili(u, 'hesap_kapat')
                    when 'sustur' then oyun.yetkili(u, 'sustur')
                    else coalesce((select yonetici from oyun.profiller where id = u), false) or oyun.bas_mod(u) end
$$;

select oyun.fn_yama('public.mod_talep_karar(bigint,boolean,text)'::regprocedure, '/* bas_mod */', array[
$a$  if not p_onay and n is null then raise exception 'Reddederken kısa bir gerekçe yaz.'; end if;$a$,
$b$  if not p_onay and n is null then raise exception 'Reddederken kısa bir gerekçe yaz.'; end if;
  /* bas_mod */ if not coalesce(p.yonetici, false) and x.hedef = p.id then raise exception 'Seninle ilgili talebe karar veremezsin.'; end if;$b$]);

-- 11) Kurucunun atama işlemi: 'bas' rütbesi (en çok 2), üç masanın yetkileri
create or replace function public.admin_mod_kaydet(p_kad text, p_birim text, p_rutbe text default 'moderator'::text, p_ek text[] default '{}'::text[], p_not text default null::text)
returns jsonb language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $$
declare p oyun.profiller := oyun.yonetici_zorunlu(); t timestamptz := oyun.simdi(); h oyun.profiller := oyun.profil_bul(p_kad);
        b record; y text[]; gecersiz text; vardi boolean; eski oyun.moderatorler; r text := coalesce(nullif(p_rutbe, ''), 'moderator');
        rutbe_ad text; ek text[] := coalesce(p_ek, '{}');
begin
  if h.id = p.id then raise exception 'Kendini moderatör yapamazsın; sen zaten yöneticisin.'; end if;
  if h.yonetici then raise exception '% zaten yönetici.', h.kad; end if;
  if h.yasakli then raise exception 'Hesabı kapalı oyuncu moderatör yapılamaz.'; end if;
  if r not in ('moderator','kidemli','sorumlu','bas') then raise exception 'Geçersiz rütbe.'; end if;
  select * into b from oyun.mod_birim_tanim() x where x.kod = p_birim;
  if b.kod is null then raise exception 'Bir uzmanlık birimi seç.'; end if;
  select string_agg(x, ', ') into gecersiz from unnest(ek) x where x not in (select kod from oyun.mod_yetki_tanim());
  if gecersiz is not null then raise exception 'Geçersiz yetki: %', gecersiz; end if;
  select * into eski from oyun.moderatorler where user_id = h.id for update;
  vardi := eski.user_id is not null;
  if r = 'bas' and (select count(*) from oyun.moderatorler x where x.rutbe = 'bas' and x.user_id <> h.id) >= 2 then
    raise exception 'En çok 2 baş moderatör olabilir. Önce mevcut baş moderatörlerden birinin rütbesini değiştir.';
  end if;
  -- baş moderatörlükten indirilirken üç masanın yetkileri "ek yetki" olarak kalmasın
  if vardi and eski.rutbe = 'bas' and r <> 'bas' then
    ek := array(select x from unnest(ek) x where x <> all(oyun.bas_mod_yetkiler()) or x = any(b.yetkiler));
  end if;
  select array_agg(distinct x order by x) into y
    from unnest(b.yetkiler || ek || array['kayit'] || case when r = 'bas' then oyun.bas_mod_yetkiler() else '{}'::text[] end) x
   where nullif(btrim(x), '') is not null;
  insert into oyun.moderatorler(user_id, yetkiler, atayan, zaman, ana_gorev, gorev_notu, rutbe)
  values (h.id, y, p.id, t, b.kod, nullif(left(btrim(coalesce(p_not, '')), 300), ''), r)
  on conflict (user_id) do update set yetkiler = excluded.yetkiler, atayan = excluded.atayan, ana_gorev = excluded.ana_gorev,
                                      gorev_notu = excluded.gorev_notu, rutbe = excluded.rutbe,
                                      yedek_gorev = case when moderatorler.yedek_gorev = excluded.ana_gorev then null else moderatorler.yedek_gorev end;
  rutbe_ad := case r when 'bas' then 'Baş moderatör' when 'sorumlu' then 'Birim sorumlusu' when 'kidemli' then 'Kıdemli moderatör' else 'Moderatör' end;
  if r = 'bas' and (not vardi or eski.rutbe is distinct from 'bas') then
    perform oyun.bildir(h.id, format('Oyun kurucusu seni BAŞ MODERATÖR yaptı (ana masan: %s). Üç masanın (İçerik, Oyuncu, Finans/MASAK) bütün işlerini tek imzayla yapabilir, moderatörlerin kararlarını gözden geçirip geri alabilir, ekibin masalarını düzenleyip talimat verebilirsin. Kurucu yokken onun yerine "Yöneticiye ilet" taleplerine sen karar verirsin. Moderatör atama, hesap kapatma ve kurucunun kararları kurucuda kalır. Oyunculara yine "Oyun Yöneticisi" kodunla görünürsün. Moderasyon Merkezi › Ekip yönetimi.', b.ad), t);
    perform oyun.mod_log(p, case when vardi then 'moderator_birim' else 'moderator_ata' end, h.kad, format('%s · %s', b.ad, rutbe_ad));
    if not vardi then
      perform oyun.bildir(h.id, 'Göreve başlamadan önce Moderasyon Merkezi''nde gizlilik ve tarafsızlık sözleşmesini kabul et.', t);
    end if;
  elsif not vardi then
    perform oyun.bildir(h.id, format('Oyun yönetimi seni moderatör yaptı. Birimin: %s (%s). Görevine Profilim › Moderasyon Merkezi''nden ulaşırsın. Her moderatör yeni oyuncu başvurularını da onaylayabilir.', b.ad, rutbe_ad), t);
    perform oyun.mod_log(p, 'moderator_ata', h.kad, format('%s · %s', b.ad, rutbe_ad));
  elsif eski.ana_gorev is distinct from b.kod or eski.rutbe is distinct from r or eski.yetkiler is distinct from y then
    perform oyun.bildir(h.id, format('Moderatörlük görevin güncellendi: %s · %s.', b.ad, rutbe_ad), t);
    perform oyun.mod_log(p, 'moderator_birim', h.kad, format('%s · %s · ek: %s', b.ad, rutbe_ad, coalesce(array_to_string(oyun.mod_ek_yetkiler(b.kod, y), ', '), '')));
  end if;
  return public.admin_mod_ekip();
end $$;

-- Ekip listesinde baş moderatör en üstte; "ek yetki" listesine üç masanın yetkileri yazılmaz
select oyun.fn_yama('public.admin_mod_ekip()'::regprocedure, '/* bas_mod */', array[
$a$'ek', to_jsonb(oyun.mod_ek_yetkiler(m.ana_gorev, m.yetkiler)),$a$,
$b$'ek', to_jsonb(case when m.rutbe = 'bas' /* bas_mod */ then array(select x from unnest(oyun.mod_ek_yetkiler(m.ana_gorev, m.yetkiler)) x where x <> all(oyun.bas_mod_yetkiler()))
                          else oyun.mod_ek_yetkiler(m.ana_gorev, m.yetkiler) end),$b$,
$a$order by m.ana_gorev nulls last, (m.rutbe = 'sorumlu') desc, pr.kad)$a$,
$b$order by (m.rutbe = 'bas') desc, m.ana_gorev nulls last, (m.rutbe = 'sorumlu') desc, pr.kad)$b$]);

select oyun.fn_yama('public.mod_merkez()'::regprocedure, '/* bas_mod */', array[
$a$order by (x.rutbe = 'sorumlu') desc, (x.rutbe = 'kidemli') desc, pr.kad$a$,
$b$order by (x.rutbe = 'bas') desc /* bas_mod */, (x.rutbe = 'sorumlu') desc, (x.rutbe = 'kidemli') desc, pr.kad$b$]);

-- 12) Denetim günlüğü: baş moderatör bütün moderatörlerin günlüğünü görür (kurucunun kayıtları hariç)
create or replace function public.mod_gunluk(p_kad text default null::text, p_limit integer default 80, p_once bigint default null::bigint)
returns jsonb language plpgsql stable security definer set search_path to 'oyun', 'public', 'pg_temp' as $$
declare p oyun.profiller := oyun.mod_uye_zorunlu(); v_kisi uuid; lim int := least(greatest(coalesce(p_limit, 80), 10), 200);
        v_ekip boolean := false; h oyun.profiller;
begin
  if p.yonetici then
    if nullif(btrim(coalesce(p_kad, '')), '') is not null then v_kisi := (oyun.profil_bul(p_kad)).id; end if;
  elsif oyun.bas_mod(p.id) then
    if nullif(btrim(coalesce(p_kad, '')), '') is not null then
      h := oyun.profil_bul(p_kad);
      if coalesce(h.yonetici, false) then raise exception 'Kurucunun işlem günlüğü yalnız kurucuya açıktır.'; end if;
      v_kisi := h.id;
    else
      v_ekip := true;
    end if;
  else
    v_kisi := p.id;
  end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', k.id, 'zaman', k.zaman, 'kad', k.kad, 'islem', k.islem, 'hedef', k.hedef, 'ayrinti', k.ayrinti) order by k.id desc)
    from (select * from oyun.mod_kayit z
           where (v_kisi is null or z.user_id = v_kisi)
             and (not v_ekip or exists (select 1 from oyun.moderatorler mm where mm.user_id = z.user_id))
             and (p_once is null or z.id < p_once)
           order by z.id desc limit lim) k), '[]'::jsonb);
end $$;

-- 13) Baş moderatörün ekip araçları
create or replace function public.basmod_ekip()
returns jsonb language plpgsql stable security definer set search_path to 'oyun', 'public', 'pg_temp' as $$
declare p oyun.profiller := oyun.bas_zorunlu(); t timestamptz := oyun.simdi();
begin
  return jsonb_build_object(
    'zaman', t,
    'birimler', (select jsonb_agg(jsonb_build_object('kod', b.kod, 'ad', b.ad, 'renk', b.renk, 'ikon', b.ikon, 'hedef', b.hedef,
                   'yedek', oyun.mod_birim_yedek(b.kod), 'yedek_acik', oyun.mod_yedek_acik(b.kod),
                   'en_eski', case when b.kod in ('oyuncu', 'finans') then oyun.mod_kuyruk_en_eski(b.kod) end) order by b.sira)
                 from oyun.mod_birim_tanim() b),
    'moderatorler', coalesce((select jsonb_agg(jsonb_build_object(
          'kad', pr.kad, 'ad_soyad', pr.ad_soyad, 'kod', oyun.mod_kod(m.user_id), 'birim', m.ana_gorev, 'rutbe', m.rutbe,
          'yedek', oyun.mod_yedek_birim(m.user_id), 'yedek_ozel', m.yedek_gorev, 'sozlesme', m.sozlesme_at is not null,
          'cevrimici', pr.son_gorulme > t - interval '15 minutes', 'son_gorulme', pr.son_gorulme, 'yasakli', coalesce(pr.yasakli, false),
          'islem_1g', (select count(*) from oyun.mod_kayit k where k.user_id = m.user_id and k.zaman > t - interval '1 day'),
          'islem_7g', (select count(*) from oyun.mod_kayit k where k.user_id = m.user_id and k.zaman > t - interval '7 days'),
          'son_islem', (select max(k.zaman) from oyun.mod_kayit k where k.user_id = m.user_id),
          'ben', m.user_id = p.id)
        order by (m.rutbe = 'bas') desc, m.ana_gorev nulls last, pr.kad)
      from oyun.moderatorler m join oyun.profiller pr on pr.id = m.user_id), '[]'::jsonb));
end $$;

create or replace function oyun.bas_hedef_mod(p oyun.profiller, p_kad text)
returns oyun.moderatorler language plpgsql set search_path to '' as $$
declare h oyun.profiller := oyun.profil_bul(p_kad); m oyun.moderatorler;
begin
  select * into m from oyun.moderatorler where user_id = h.id for update;
  if m.user_id is null then raise exception '% moderatör değil.', h.kad; end if;
  if not coalesce(p.yonetici, false) then
    if h.id = p.id then raise exception 'Kendi masanı değiştiremezsin; kurucuya yaz.'; end if;
    if m.rutbe = 'bas' then raise exception 'Baş moderatörün görevini yalnız kurucu değiştirir.'; end if;
  end if;
  return m;
end $$;

create or replace function public.basmod_masa_ata(p_kad text, p_birim text)
returns jsonb language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $$
declare p oyun.profiller := oyun.bas_zorunlu(); t timestamptz := oyun.simdi(); m oyun.moderatorler := oyun.bas_hedef_mod(p, p_kad);
        b record; y text[]; v_eski text;
begin
  select * into b from oyun.mod_birim_tanim() x where x.kod = p_birim;
  if b.kod is null then raise exception 'Geçersiz masa.'; end if;
  if m.ana_gorev = b.kod then raise exception 'Bu moderatör zaten % görevinde.', b.ad; end if;
  v_eski := coalesce(oyun.mod_birim_ad(m.ana_gorev), 'birimsiz');
  select array_agg(distinct x order by x) into y
    from unnest(b.yetkiler || oyun.mod_ek_yetkiler(m.ana_gorev, m.yetkiler) || array['kayit']) x where nullif(btrim(x), '') is not null;
  if m.rutbe = 'bas' then y := (select array_agg(distinct x order by x) from unnest(y || oyun.bas_mod_yetkiler()) x); end if;
  update oyun.moderatorler set ana_gorev = b.kod, yetkiler = y,
         yedek_gorev = case when yedek_gorev = b.kod then null else yedek_gorev end
   where user_id = m.user_id;
  perform oyun.bildir(m.user_id, format('Moderasyon: masan değiştirildi. Yeni görevin: %s. Kuyrukların ve yetkilerin buna göre güncellendi.', b.ad), t);
  perform oyun.mod_log(p, 'bas_masa', oyun.kad(m.user_id), format('%s → %s', v_eski, b.ad));
  if not coalesce(p.yonetici, false) then
    perform oyun.mod_kurucu_bildir(format('Baş moderatör %s, %s adlı moderatörün masasını değiştirdi: %s → %s.', p.kad, oyun.kad(m.user_id), v_eski, b.ad), t);
  end if;
  return public.basmod_ekip();
end $$;

create or replace function public.basmod_yedek_ata(p_kad text, p_yedek text default null)
returns jsonb language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $$
declare p oyun.profiller := oyun.bas_zorunlu(); m oyun.moderatorler := oyun.bas_hedef_mod(p, p_kad);
        y text := nullif(btrim(coalesce(p_yedek, '')), ''); v_etkin text;
begin
  if y is not null then
    if not exists (select 1 from oyun.mod_birim_tanim() b where b.kod = y) then raise exception 'Geçersiz yedek masa.'; end if;
    if y = m.ana_gorev then raise exception 'Yedek masa, ana masayla aynı olamaz.'; end if;
  end if;
  update oyun.moderatorler set yedek_gorev = y where user_id = m.user_id;
  v_etkin := oyun.mod_yedek_birim(m.user_id);
  if v_etkin is not null then
    perform oyun.bildir(m.user_id, format('Moderasyon: yedek masan %s. O masada iş birikirse ya da nöbet boş kalırsa yetkileri sana da açılır.', oyun.mod_birim_ad(v_etkin)), oyun.simdi());
  end if;
  perform oyun.mod_log(p, 'bas_yedek', oyun.kad(m.user_id), coalesce(y, 'varsayılan') || coalesce(' → ' || oyun.mod_birim_ad(v_etkin), ''));
  return public.basmod_ekip();
end $$;

create or replace function public.basmod_talimat(p_hedef text, p_metin text)
returns jsonb language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $$
declare p oyun.profiller := oyun.bas_zorunlu(); t timestamptz := oyun.simdi(); hd text := btrim(coalesce(p_hedef, ''));
        mt text := btrim(coalesce(p_metin, '')); v_kisi uuid; r record; n int := 0; v_ad text; v_imza text;
begin
  if char_length(mt) < 5 or char_length(mt) > 600 then raise exception 'Talimat 5-600 karakter olmalı.'; end if;
  if not coalesce(p.yonetici, false)
     and (select count(*) from oyun.mod_kayit k where k.user_id = p.id and k.islem = 'bas_talimat' and k.zaman > t - interval '24 hours') >= 40 then
    raise exception 'Son 24 saatte 40 talimat gönderdin; günlük sınır doldu.';
  end if;
  if hd = '' then hd := 'hepsi'; end if;
  if hd = 'hepsi' then v_ad := 'bütün ekip';
  elsif exists (select 1 from oyun.mod_birim_tanim() b where b.kod = hd) then v_ad := oyun.mod_birim_ad(hd);
  else
    v_kisi := (oyun.profil_bul(hd)).id;
    if not exists (select 1 from oyun.moderatorler where user_id = v_kisi) then raise exception '% moderatör değil.', hd; end if;
    v_ad := oyun.kad(v_kisi);
  end if;
  v_imza := case when coalesce(p.yonetici, false) then 'Oyun Kurucusu' else 'Baş Moderatör ' || coalesce(oyun.mod_kod(p.id), p.kad) end;
  for r in select m.user_id from oyun.moderatorler m join oyun.profiller pr on pr.id = m.user_id
            where not coalesce(pr.yasakli, false) and m.user_id <> p.id
              and (hd = 'hepsi' or m.ana_gorev = hd or m.user_id = v_kisi)
            limit 200 loop
    perform oyun.bildir(r.user_id, format('Moderasyon talimatı (%s → %s): %s', v_imza, v_ad, mt), t);
    n := n + 1;
  end loop;
  if n = 0 then raise exception 'Bu hedefte talimat gönderilecek moderatör yok.'; end if;
  perform oyun.mod_log(p, 'bas_talimat', v_ad, format('%s kişi · %s', n, left(mt, 200)));
  return jsonb_build_object('gonderilen', n, 'hedef', v_ad);
end $$;

revoke all on function public.basmod_ekip() from public, anon;
revoke all on function public.basmod_masa_ata(text, text) from public, anon;
revoke all on function public.basmod_yedek_ata(text, text) from public, anon;
revoke all on function public.basmod_talimat(text, text) from public, anon;
grant execute on function public.basmod_ekip() to authenticated;
grant execute on function public.basmod_masa_ata(text, text) to authenticated;
grant execute on function public.basmod_yedek_ata(text, text) to authenticated;
grant execute on function public.basmod_talimat(text, text) to authenticated;
revoke all on function oyun.bas_mod(uuid) from public, anon, authenticated;
revoke all on function oyun.bas_mod_yetkiler() from public, anon, authenticated;
revoke all on function oyun.bas_zorunlu() from public, anon, authenticated;
revoke all on function oyun.bas_hedef_mod(oyun.profiller, text) from public, anon, authenticated;
