-- 04.12.2026 · YENİ OYUNCU: Ercan'ın kabul ettiği üç karar ("Önerilerinin hepsini kabul ediyorum")
--   1) HIZLI GİRİŞ: otomatik kontrolden temiz geçen başvuru anında açılır (karakter hemen oluşur), moderatör SONRADAN inceler.
--      Temiz = daha önce reddedilmemiş + cihaz kaydı var ve hiçbir cihaz/bağlantı uyarısı yok + aynı bağlantıdan son 24 saatte
--      3'ten az yeni hesap + ad soyad gerçekçi görünüyor + küfür/yasaklı kelime yok. Diğer bütün başvurular eskisi gibi
--      moderatör onayını bekler. Sonradan inceleme, mağazadaki uygulamanın Kayıt masasında "bekleyen" kart olarak görünür:
--      Kabul = uygun; Reddet = ad/kullanıcı adı sıfırlanır + ücretsiz ad değiştirme hakkı (mükerrer hesapta engel işlemi).
--      Kapatmak: update oyun.yeni_oyuncu_ayar set hizli_giris = false where id;
--   2) Yeni oyuncunun ilk 72 saatinde imza günü / seçim standı / "ilimizde" bildirimleri TELEFONA gitmez (uygulama içinde durur).
--      Ayar: yeni_oyuncu_ayar.push_sessiz_saat (0 = kapalı), push_sessiz_kalip.
--   3) Başlangıç ödülü için PORTRE yeter; biyografi isteğe bağlı (parti içi seçimlerde oy şartı değişmedi).
-- zz_20261204_yeni_oyuncu_yolculuk'tan SONRA.

alter table oyun.yeni_oyuncu_ayar
  add column if not exists hizli_giris boolean not null default true,
  add column if not exists hizli_saatlik_sinir integer not null default 60,
  add column if not exists push_sessiz_saat integer not null default 72,
  add column if not exists push_sessiz_kalip text not null default '^(İmza günü:|.* seçim standı açtı|.* ilimizde: )';
alter table oyun_yonetim.kayit_basvurulari
  add column if not exists otomatik boolean not null default false,
  add column if not exists inceleme text,
  add column if not exists inceleyen uuid,
  add column if not exists inceleme_at timestamptz;
create index if not exists kayit_basvurulari_sonradan_idx on oyun_yonetim.kayit_basvurulari (karar_at) where otomatik and inceleme is null;

/* ---------- 1) Hızlı giriş ---------- */
-- null = temiz (anında açılır); metin = neden moderatör onayına kaldığı.
create or replace function oyun_yonetim.hizli_giris_engel(u uuid, p_kad text, p_ad text)
returns text language plpgsql stable security definer set search_path to '' as $$
declare a oyun.yeni_oyuncu_ayar; w jsonb; n text := oyun_yonetim.isim_norm(p_ad); k text; kel text[];
begin
  select * into a from oyun.yeni_oyuncu_ayar where id;
  if not coalesce(a.aktif and a.hizli_giris, false) then return 'kapalı'; end if;
  if exists (select 1 from oyun_yonetim.kayit_karar_log l where l.user_id = u and l.karar = 'ret')
     or coalesce((select b.red_sayisi from oyun_yonetim.kayit_basvurulari b where b.user_id = u), 0) > 0 then return 'önceki ret'; end if;
  if a.hizli_saatlik_sinir > 0 and (select count(*) from oyun_yonetim.kayit_basvurulari b
       where b.otomatik and b.karar_at > now() - interval '1 hour') >= a.hizli_saatlik_sinir then return 'saatlik sınır'; end if;
  if not exists (select 1 from oyun.oturumlar o where o.user_id = u) then return 'cihaz bilgisi yok'; end if;
  w := oyun.cihaz_basvuru_uyari(u);
  if jsonb_array_length(coalesce(w -> 'satirlar', '[]'::jsonb)) > 0 then return 'cihaz uyarısı'; end if;
  if (select count(distinct o2.user_id) from oyun.oturumlar o1 join oyun.oturumlar o2 on o2.ip = o1.ip and o2.user_id <> o1.user_id
       where o1.user_id = u and o1.ip is not null and o2.ilk > now() - interval '24 hours') >= 3 then return 'aynı bağlantıdan çok yeni hesap'; end if;
  kel := string_to_array(n, ' ');
  if coalesce(array_length(kel, 1), 0) < 2 or array_length(kel, 1) > 4 then return 'ad soyad biçimi'; end if;
  foreach k in array kel loop
    if char_length(k) < 2 or k !~ '[aeiou]' or k ~ '(.)\1\1' or k ~ '[^aeiou]{5}' then return 'ad soyad gerçekçi görünmüyor'; end if;
  end loop;
  if n ~ '(^| )(ad|adi|soyad|soyadi|isim|ismi|deneme|test|oyuncu|kullanici|asd|asdf|qwe|qwer|abc|xyz|yok|anonim|admin|moderator|kimse|bilinmiyor|falan|filan)( |$)' then
    return 'ad soyad gerçekçi görünmüyor'; end if;
  if oyun.kufurlu(p_ad) or oyun.kufurlu(p_kad) then return 'uygunsuz kelime'; end if;
  return null;
end $$;
revoke all on function oyun_yonetim.hizli_giris_engel(uuid, text, text) from public, anon, authenticated;

-- Başvuru gönderilince: temizse karakter aynı işlemde açılır (uygulama basla() ile doğrudan oyuna girer).
-- Hata olursa (tetikleyici vb.) başvuru eskisi gibi "beklemede" kalır; kayıt hiçbir durumda bozulmaz.
select oyun._yama('public.kayit_basvuru_gonder(text,integer,text)',
  $a$  return jsonb_build_object('durum','beklemede');$a$,
  $b$  /*hizli_giris*/ begin
    if oyun_yonetim.hizli_giris_engel(u, k, a) is null then
      update oyun_yonetim.kayit_basvurulari
         set durum='onaylandi', karar_at=clock_timestamp(), karar_veren=null, otomatik=true, inceleme=null, inceleyen=null, inceleme_at=null
       where user_id=u;
      insert into oyun.profiller(id,kad,il_id,il_at,olusturma,yonetici,ad_soyad)
        select u, k, p_il, clock_timestamp(), clock_timestamp(), false, a
        where not exists(select 1 from oyun.profiller where id=u);
      insert into oyun_yonetim.kayit_karar_log(user_id,kad,ad_soyad,ad_norm,karar,neden,veren,zaman)
      values(u, k, a, an, 'onay', 'Otomatik ön onay; moderatör sonradan inceler', null, clock_timestamp());
      return jsonb_build_object('durum','onaylandi','otomatik',true);
    end if;
  exception when others then
    raise warning 'hizli_giris: %', sqlerrm;
  end;
  return jsonb_build_object('durum','beklemede');$b$,
  '/*hizli_giris*/', true);

-- Sonradan inceleme kararı (admin_kayit_karar2 içinden çağrılır; yetki orada doğrulanmıştır).
create or replace function oyun_yonetim.kayit_sonradan_karar(p oyun.profiller, b oyun_yonetim.kayit_basvurulari, p_onay boolean, p_neden text)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare t timestamptz := clock_timestamp(); n text; h oyun.profiller; y text; sonuc text; kad_sorun boolean; ad_sorun boolean;
begin
  select * into h from oyun.profiller where id = b.user_id;
  if h.id is null then
    update oyun_yonetim.kayit_basvurulari set inceleme = 'hesap_yok', inceleyen = p.id, inceleme_at = t where user_id = b.user_id;
    return jsonb_build_object('durum', 'onaylandi', 'kad', b.kad, 'sonradan', true);
  end if;
  if p_onay then
    update oyun_yonetim.kayit_basvurulari set inceleme = 'uygun', inceleyen = p.id, inceleme_at = t where user_id = b.user_id;
    perform oyun.mod_log(p, 'kayit_inceleme_uygun', h.kad, coalesce(h.ad_soyad, ''));
    return jsonb_build_object('durum', 'onaylandi', 'kad', h.kad, 'sonradan', true);
  end if;
  n := coalesce(nullif(left(btrim(coalesce(p_neden, '')), 300), ''), 'Ad soyad ya da kullanıcı adı uygun bulunmadı.');
  if n ~* '^m[üu]kerrer' then
    -- Mükerrer hesap: var olan engel kuralları aynen işler (tek imza / ikinci imza / kurucu). Uygulanamazsa kurucuya bildirilir.
    begin
      perform public.yk_engelle(h.kad, null, n, false);
      sonuc := 'mukerrer_engel';
    exception when others then
      perform oyun.mod_kurucu_bildir(format('Kayıt sonradan inceleme: %s, ön onaylı %s (%s) hesabını mükerrer hesap olarak işaretledi; engel uygulanamadı (%s). Hesap oyunda, karar senin.',
        p.kad, h.kad, coalesce(h.ad_soyad, '—'), sqlerrm), t);
      sonuc := 'mukerrer_bildirildi';
    end;
  else
    kad_sorun := n ~* 'kullanıcı adı';
    ad_sorun := not kad_sorun or n ~* 'ad soyad';
    if ad_sorun then update oyun.profiller set ad_soyad = 'Yeni Vatandaş' where id = h.id; end if;
    if kad_sorun then
      loop
        y := 'oyuncu_' || (10000 + floor(random() * 89999))::int;
        exit when not exists (select 1 from oyun.profiller x where lower(x.kad) = y)
              and not exists (select 1 from oyun_yonetim.kayit_basvurulari x where lower(x.kad) = y);
      end loop;
      update oyun.profiller set kad = y where id = h.id;
      update oyun_yonetim.kayit_basvurulari set kad = y where user_id = h.id;
    end if;
    perform oyun.m2_jeton_ekle(h.id, 'ad_degis', 1);
    perform oyun.bildir(h.id, format('%s oyun kurallarına uygun bulunmadı: %s %s Sana bir kez ücretsiz ad değiştirme hakkı tanımlandı: Menü › Profilim''den gerçekçi bir ad soyad%s yazabilirsin. Gerçek siyasetçi ve bilinen kişi adları kullanılamaz.',
      case when ad_sorun and kad_sorun then 'Ad soyadın ve kullanıcı adın' when kad_sorun then 'Kullanıcı adın' else 'Ad soyadın' end, n,
      case when ad_sorun and kad_sorun then 'İkisi de geçici olarak değiştirildi.' when kad_sorun then format('Geçici olarak "%s" yapıldı.', y) else 'Geçici olarak "Yeni Vatandaş" yapıldı.' end,
      case when kad_sorun then ' ya da kullanıcı adı' else '' end), t);
    sonuc := 'ad_degisti';
  end if;
  update oyun_yonetim.kayit_basvurulari set inceleme = sonuc, inceleyen = p.id, inceleme_at = t where user_id = b.user_id;
  insert into oyun_yonetim.kayit_karar_log (user_id, kad, ad_soyad, ad_norm, karar, neden, veren, zaman)
  values (b.user_id, b.kad, b.ad_soyad, oyun_yonetim.isim_norm(b.ad_soyad), 'ret', left('Sonradan inceleme: ' || n, 300), p.id, t);
  perform oyun.mod_log(p, 'kayit_inceleme_ret', b.kad, coalesce(b.ad_soyad, '') || ' · ' || sonuc || ' · ' || n);
  return jsonb_build_object('durum', 'reddedildi', 'kad', b.kad, 'sonradan', true, 'sonuc', sonuc);
end $$;
revoke all on function oyun_yonetim.kayit_sonradan_karar(oyun.profiller, oyun_yonetim.kayit_basvurulari, boolean, text) from public, anon, authenticated;

select oyun._yama('public.admin_kayit_karar2(uuid,boolean,text)',
  $a$  if b.durum='onaylandi' then raise exception 'Başvuru zaten onaylanmış.'; end if;$a$,
  $b$  /*sonradan_inceleme*/ if b.durum='onaylandi' and b.otomatik and b.inceleme is null then
    return oyun_yonetim.kayit_sonradan_karar(p, b, p_onay, p_neden);
  end if;
  if b.durum='onaylandi' then raise exception 'Başvuru zaten onaylanmış.'; end if;$b$,
  '/*sonradan_inceleme*/', true);

-- Kayıt masası listesi: ön onaylı ve henüz incelenmemiş hesaplar da "bekleyen" kart olarak döner (mağazadaki uygulama da gösterir).
-- Gerçekten bekleyen başvurular önce gelsin diye ön onaylıların basvuru_at alanı "şimdi" verilir; gerçek saat uyarı satırında yazar.
create or replace function public.admin_kayit_basvurulari()
returns jsonb language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun_yonetim.kayit_yetkili();
begin
  return coalesce((
    select jsonb_agg(jsonb_build_object(
      'user_id',b.user_id,'kad',b.kad,'ad_soyad',b.ad_soyad,'il',i.ad,
      'olusturma',b.olusturma,'basvuru_at',case when b.sonradan then now() else b.basvuru_at end,
      'durum',case when b.sonradan then 'beklemede' else b.durum end,'karar_at',b.karar_at,
      'karar_veren',case when b.otomatik and b.karar_veren is null
                         then coalesce(oyun.kad(b.inceleyen) || ' · sonradan inceleme', 'Otomatik ön onay') else oyun.kad(b.karar_veren) end,
      'ret_neden',b.ret_neden,'red_sayisi',b.red_sayisi,'sonradan',b.sonradan,
      'uyari',case when b.durum='beklemede' or b.sonradan then oyun_yonetim.isim_uyari(b.ad_soyad) end,
      /* cihaz_yasak */ 'cihaz_uyari',case when b.durum='beklemede' then oyun.cihaz_basvuru_uyari(b.user_id)
        when b.sonradan then jsonb_build_object('guclu', false, 'ozet', null, 'satirlar', jsonb_build_array(jsonb_build_object('seviye', 'bilgi', 'metin',
          format('ÖN ONAYLI HESAP · sonradan inceleme. Otomatik kontrolden geçti ve %s''de oyuna alındı. Ad soyad ve kullanıcı adı uygunsa Kabul et. Reddedersen ad (ya da kullanıcı adı) sıfırlanır ve oyuncuya ücretsiz ad değiştirme hakkı verilir; "Mükerrer hesap" gerekçesinde engel işlemi başlar.',
                 oyun.tr_tarih_saat(b.karar_at))))) end,
      'onceki_red',(select jsonb_agg(jsonb_build_object('ad_soyad',l.ad_soyad,'neden',l.neden,'veren',oyun.kad(l.veren),'zaman',l.zaman) order by l.zaman desc)
                      from oyun_yonetim.kayit_karar_log l where l.user_id=b.user_id and l.karar='ret')
    ) order by (b.durum='beklemede') desc, b.sonradan desc, b.basvuru_at desc nulls last, b.olusturma desc)
    from (select x.*, (x.durum='onaylandi' and x.otomatik and x.inceleme is null
                       and exists (select 1 from oyun.profiller pp where pp.id = x.user_id and not pp.yasakli)) as sonradan
            from oyun_yonetim.kayit_basvurulari x where x.basvuru_at is not null
           order by (x.durum='beklemede') desc, (x.durum='onaylandi' and x.otomatik and x.inceleme is null) desc, x.basvuru_at desc nulls last limit 300) b
    left join oyun.iller i on i.id=b.il_id
  ),'[]'::jsonb);
end $$;

-- Moderatör merkezindeki Kayıt kuyruğu sayısı sonradan incelenecekleri de sayar; "en eski" yalnız gerçekten bekleyenlerden.
select oyun._yama('public.mod_merkez()',
  $a$jsonb_build_object\('sayi', count\(\*\), 'en_eski', min\(basvuru_at\)\)\s+from oyun_yonetim\.kayit_basvurulari where durum = 'beklemede' and basvuru_at is not null$a$,
  $b$jsonb_build_object('sayi', count(*), 'en_eski', min(basvuru_at) filter (where durum = 'beklemede')) /*sonradan_sayi*/
                 from oyun_yonetim.kayit_basvurulari where (durum = 'beklemede' or (durum = 'onaylandi' and otomatik and inceleme is null)) and basvuru_at is not null$b$,
  '/*sonradan_sayi*/');

/* ---------- 2) Yeni oyuncuya ilk günlerde tanıtım bildirimleri telefona gitmez ---------- */
select oyun._yama('oyun.push_kisiye_tur(uuid,text,text,text,text,jsonb)',
  $a$  if not exists (select 1 from oyun.cihazlar where user_id = u) then return; end if;$a$,
  $b$  if not exists (select 1 from oyun.cihazlar where user_id = u) then return; end if;
  /*yo_sessiz*/ if p_tur <> 'ozel' and exists (select 1 from oyun.profiller pr where pr.id = u and pr.olusturma > now() - interval '7 days') then
    begin
      if exists (select 1 from oyun.yeni_oyuncu_ayar y join oyun.profiller pr on pr.id = u
                  where y.id and y.aktif and y.push_sessiz_saat > 0 and pr.olusturma > now() - make_interval(hours => y.push_sessiz_saat)
                    and coalesce(p_govde, '') ~* y.push_sessiz_kalip) then return; end if;
    exception when others then null;
    end;
  end if;$b$,
  '/*yo_sessiz*/', true);

/* ---------- 3) Başlangıç ödülü için portre yeter ---------- */
select oyun._yama('oyun.rehber_durum(oyun.profiller,timestamp with time zone)',
  $a$    jsonb_build_object('kod','kimlik','ad','Portreni seç, kendini iki cümleyle tanıt','tamam',(d->>'kimlik')::boolean,'cekirdek',true,
      'neden','Nerede: alt menüde ortadaki Menü › Profilim › Portre ve biyografi. Bir portre seç; biyografiye "Ankaralı öğretmenim, eğitim için siyasetteyim" gibi iki cümle yaz. Oyuncular seni böyle tanır; parti içi seçimlerde oy için de gerekir.'),$a$,
  $b$    jsonb_build_object('kod','kimlik','ad','Portreni seç' /*yo_portre*/,
      'tamam', exists (select 1 from oyun.oyuncu_kimlik kk where kk.user_id = p.id and kk.avatar is not null),'cekirdek',true,
      'neden','Nerede: alt menüde ortadaki Menü › Profilim › Portre ve biyografi. Bir portre seçmen yeter. Biyografi isteğe bağlı: iki cümleyle kendini tanıtırsan oyuncular seni daha iyi tanır; parti içi seçimlerde (ön seçim, kurultay) oy için portre ve biyografi birlikte gerekir.'),$b$,
  '/*yo_portre*/', true);
update oyun.uygulama_ayar
   set deger = to_jsonb(replace(deger #>> '{}', 'sohbete selam yaz, portreni seç.', 'sohbete selam yaz, portreni seç (biyografi isteğe bağlı).')), guncelleme = now()
 where anahtar = 'rehber_kart_2' and (deger #>> '{}') like '%sohbete selam yaz, portreni seç.%';

/* ---------- 4) Mükerrer hesap: otomatik ret (Ercan, 04.12.2026 12.06) ---------- */
-- "Aynı cihazda 2. kez hesap açan veya cihazda engelli hesap olup 2. hesabı açmaya çalışan oyuncular direkt reddedilsin."
-- Aynı cihazda başka (açık) hesap varsa başvuru moderatöre düşmeden reddedilir; oyuncu ret ekranında gerekçeyi görür.
-- Cihazında engelli hesap olan zaten kapıda durduruluyordu (oyun.cihaz_basvuru_kapi); buradaki 'engelli' dalı onun yedeğidir.
-- Yalnız internet bağlantısı aynı olanlar reddedilmez; moderatör onayına gider. Kendi sildiği hesaplar ve muaf cihazlar sayılmaz.
-- Kapatmak: update oyun.yeni_oyuncu_ayar set mukerrer_ret = false where id;
alter table oyun.yeni_oyuncu_ayar add column if not exists mukerrer_ret boolean not null default true;

create or replace function oyun.cihaz_mukerrer(h uuid)
returns jsonb language plpgsql stable security definer set search_path to '' as $$
declare t timestamptz := oyun.simdi(); v text;
begin
  if oyun.cihaz_yasak_muaf(h) then return null; end if;
  select string_agg(distinct p.kad, ', ') into v
    from oyun.oturumlar a join oyun.oturumlar b on b.cihaz = a.cihaz and b.user_id <> a.user_id
    join oyun.profiller p on p.id = b.user_id
   where a.user_id = h and a.cihaz is not null and a.cihaz is distinct from a.iz
     and p.yasakli and (p.engel_bitis is null or p.engel_bitis > t) and not oyun.cihaz_kendi_silme(p.engel_neden, p.kad);
  if v is not null then return jsonb_build_object('tur', 'engelli', 'kad', v); end if;
  select string_agg(distinct p.kad, ', ') into v
    from oyun.oturumlar a join oyun.oturumlar b on b.cihaz = a.cihaz and b.user_id <> a.user_id
    join oyun.profiller p on p.id = b.user_id
   where a.user_id = h and a.cihaz is not null and a.cihaz is distinct from a.iz
     and not (p.yasakli and (p.engel_bitis is null or p.engel_bitis > t)) and not oyun.cihaz_kendi_silme(p.engel_neden, p.kad);
  if v is not null then return jsonb_build_object('tur', 'acik', 'kad', v); end if;
  return null;
end $$;
revoke all on function oyun.cihaz_mukerrer(uuid) from public, anon, authenticated;

create or replace function oyun_yonetim.mukerrer_otomatik_ret(u uuid)
returns boolean language plpgsql security definer set search_path to '' as $$
declare a oyun.yeni_oyuncu_ayar; m jsonb; b oyun_yonetim.kayit_basvurulari; n text; t timestamptz := clock_timestamp();
begin
  select * into a from oyun.yeni_oyuncu_ayar where id;
  if not coalesce(a.aktif and a.mukerrer_ret, false) then return false; end if;
  m := oyun.cihaz_mukerrer(u);
  if m is null then return false; end if;
  select * into b from oyun_yonetim.kayit_basvurulari where user_id = u;
  n := case when m ->> 'tur' = 'engelli'
            then 'Bu cihazda engellenmiş bir hesap var; engelli oyuncu yeni hesap açamaz.'
            else 'Bu cihazda zaten bir hesap var; aynı cihazdan ikinci hesap açılamaz. Kendi hesabınla giriş yap.' end
       || ' Farklı ad soyadla yeniden başvurmak sonucu değiştirmez. Yanlışlık olduğunu düşünüyorsan: ' || oyun.iletisim();
  update oyun_yonetim.kayit_basvurulari
     set durum = 'reddedildi', karar_at = t, karar_veren = null, ret_neden = n, red_sayisi = red_sayisi + 1
   where user_id = u;
  insert into oyun_yonetim.kayit_karar_log (user_id, kad, ad_soyad, ad_norm, karar, neden, veren, zaman)
  values (u, b.kad, null, null, 'ret', left(format('Otomatik ret · mükerrer hesap (%s: %s) · başvuru adı: %s',
            case when m ->> 'tur' = 'engelli' then 'aynı cihazda engelli hesap' else 'aynı cihazda başka hesap' end, m ->> 'kad', coalesce(b.ad_soyad, '—')), 300), null, t);
  return true;
end $$;
revoke all on function oyun_yonetim.mukerrer_otomatik_ret(uuid) from public, anon, authenticated;

select oyun._yama('public.kayit_basvuru_gonder(text,integer,text)',
  $a$  /*hizli_giris*/ begin$a$,
  $b$  /*mukerrer_ret*/ if oyun_yonetim.mukerrer_otomatik_ret(u) then
    return jsonb_build_object('durum','reddedildi','otomatik',true);
  end if;
  /*hizli_giris*/ begin$b$,
  '/*mukerrer_ret*/', true);
select oyun._yama('public.admin_kayit_basvurulari()',
  $a$'karar_veren',case when b\.otomatik and b\.karar_veren is null$a$,
  $b$'karar_veren',case when b.durum='reddedildi' and b.karar_veren is null and b.karar_at is not null then 'Otomatik ret' /*oto_ret*/ when b.otomatik and b.karar_veren is null$b$,
  '/*oto_ret*/');
/* ---------- 5) Ad / kullanıcı adı reddi oyuncuyu engellemez (Ercan, 04.12.2026 12.20) ---------- */
-- 04.12.2026 · AD / KULLANICI ADI REDDİ OYUNCUYU ENGELLEMEZ (Ercan: "kullanıcı adı veya isim soyisimden red gelirse oyuncuya bildirim gitsin,
-- ücretsiz değiştir seçeneği çıksın, değiştirsin, oyundan engellenmesin")
-- Ret gerekçesi ad soyad / kullanıcı adı ile ilgiliyse (mükerrer hesap değilse) oyuncu reddedilmez:
--   · ad soyad sorunu: ad soyad boşaltılır → Menü › Profilim'de "Ad soyad ekle" düğmesi çıkar (ilk ekleme ücretsiz, hak gerekmez);
--   · kullanıcı adı sorunu: geçici "oyuncu_NNNNN" verilir + 1 ücretsiz ad değiştirme hakkı → Mağaza'da "ad değiştirme hakkın var · Kullan";
--   · oyuncuya ne yapacağını anlatan bildirim gider. Bekleyen başvuruda karakter de açılır (oyuna girer).
-- Mükerrer hesap ve ad dışındaki gerekçeler eskisi gibi reddeder. Cihaz yasağı / güçlü cihaz uyarısı olan başvuru da eskisi gibi reddedilir.
create or replace function oyun_yonetim.ad_red_mi(n text)
returns boolean language sql immutable set search_path to '' as $$
  select coalesce(n, '') !~* 'm[üu]kerrer|yedek hesap|ikinci hesap|tekrar(la)? başvuru'
     and (n is null or btrim(n) = '' or n ~* 'ad soyad|ad ve soyad|soyad|kullanıcı adı|nick|isim|siyasetçi|bilinen|hakaret|argo|uygunsuz|gerçekçi|yanıltıcı')
$$;

create or replace function oyun_yonetim.ad_red_uygula(p oyun.profiller, u uuid, p_neden text, t timestamptz)
returns text language plpgsql security definer set search_path to '' as $$
declare n text := coalesce(nullif(left(btrim(coalesce(p_neden, '')), 300), ''), 'Ad soyad ya da kullanıcı adı uygun bulunmadı.');
  kad_sorun boolean; ad_sorun boolean; y text; m text;
begin
  kad_sorun := n ~* 'kullanıcı adı|nick';
  ad_sorun := n ~* 'ad soyad|ad ve soyad|soyad|isim|siyasetçi|bilinen|gerçekçi' or not kad_sorun;
  if ad_sorun then update oyun.profiller set ad_soyad = null where id = u; end if;
  if kad_sorun then
    loop
      y := 'oyuncu_' || (10000 + floor(random() * 89999))::int;
      exit when not exists (select 1 from oyun.profiller x where lower(x.kad) = y)
            and not exists (select 1 from oyun_yonetim.kayit_basvurulari x where lower(x.kad) = y);
    end loop;
    update oyun.profiller set kad = y where id = u;
    update oyun_yonetim.kayit_basvurulari set kad = y where user_id = u;
    perform oyun.m2_jeton_ekle(u, 'ad_degis', 1);
  end if;
  m := format('%s oyun kurallarına uygun bulunmadı (%s). Hesabın açık, oyuna devam edebilirsin; yalnız ',
         case when ad_sorun and kad_sorun then 'Ad soyadın ve kullanıcı adın' when kad_sorun then 'Kullanıcı adın' else 'Ad soyadın' end, rtrim(n, '. '))
    || case when ad_sorun and kad_sorun then format('ikisini de ücretsiz değiştir: Menü › Profilim › "Ad soyad ekle" ile gerçekçi bir ad soyad yaz; kullanıcı adın geçici olarak "%s" yapıldı, Mağaza''daki "Ad değiştirme hakkın var › Kullan" ile yenisini seç.', y)
            when kad_sorun then format('kullanıcı adını ücretsiz değiştir: geçici olarak "%s" yapıldı. Mağaza''daki "Ad değiştirme hakkın var › Kullan" ile yeni bir kullanıcı adı seç.', y)
            else 'ad soyadını ücretsiz değiştir: Menü › Profilim › "Ad soyad ekle" ile gerçekçi bir ad soyad yaz.' end
    || ' Gerçek siyasetçi ve kamuoyunca bilinen kişi adları kullanılamaz.';
  perform oyun.bildir(u, m, t + interval '3 seconds');
  begin perform oyun.yo_push(u, 'ad_red_' || extract(epoch from t)::bigint, 'Adını değiştirmen gerekiyor', left(m, 180), '{"ekran":"bildirim"}'::jsonb, false);
  exception when others then null; end;
  return case when ad_sorun and kad_sorun then 'ad_kad' when kad_sorun then 'kad' else 'ad' end;
end $$;
revoke all on function oyun_yonetim.ad_red_uygula(oyun.profiller, uuid, text, timestamptz) from public, anon, authenticated;

-- Sonradan incelemedeki ad reddi de aynı yolu kullanır ("Yeni Vatandaş" yerine boş ad + Profilim'de ücretsiz ekleme).
create or replace function oyun_yonetim.kayit_sonradan_karar(p oyun.profiller, b oyun_yonetim.kayit_basvurulari, p_onay boolean, p_neden text)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare t timestamptz := clock_timestamp(); n text; h oyun.profiller; sonuc text;
begin
  select * into h from oyun.profiller where id = b.user_id;
  if h.id is null then
    update oyun_yonetim.kayit_basvurulari set inceleme = 'hesap_yok', inceleyen = p.id, inceleme_at = t where user_id = b.user_id;
    return jsonb_build_object('durum', 'onaylandi', 'kad', b.kad, 'sonradan', true);
  end if;
  if p_onay then
    update oyun_yonetim.kayit_basvurulari set inceleme = 'uygun', inceleyen = p.id, inceleme_at = t where user_id = b.user_id;
    perform oyun.mod_log(p, 'kayit_inceleme_uygun', h.kad, coalesce(h.ad_soyad, ''));
    return jsonb_build_object('durum', 'onaylandi', 'kad', h.kad, 'sonradan', true);
  end if;
  n := coalesce(nullif(left(btrim(coalesce(p_neden, '')), 300), ''), 'Ad soyad ya da kullanıcı adı uygun bulunmadı.');
  if not oyun_yonetim.ad_red_mi(n) then
    begin
      perform public.yk_engelle(h.kad, null, n, false);
      sonuc := 'mukerrer_engel';
    exception when others then
      perform oyun.mod_kurucu_bildir(format('Kayıt sonradan inceleme: %s, ön onaylı %s (%s) hesabını reddetti (%s); engel uygulanamadı (%s). Hesap oyunda, karar senin.',
        p.kad, h.kad, coalesce(h.ad_soyad, '—'), n, sqlerrm), t);
      sonuc := 'mukerrer_bildirildi';
    end;
  else
    sonuc := 'ad_degisti_' || oyun_yonetim.ad_red_uygula(p, h.id, n, t);
  end if;
  update oyun_yonetim.kayit_basvurulari set inceleme = sonuc, inceleyen = p.id, inceleme_at = t where user_id = b.user_id;
  insert into oyun_yonetim.kayit_karar_log (user_id, kad, ad_soyad, ad_norm, karar, neden, veren, zaman)
  values (b.user_id, b.kad, b.ad_soyad, oyun_yonetim.isim_norm(b.ad_soyad), 'ret', left('Sonradan inceleme: ' || n, 300), p.id, t);
  perform oyun.mod_log(p, 'kayit_inceleme_ret', b.kad, coalesce(b.ad_soyad, '') || ' · ' || sonuc || ' · ' || n);
  return jsonb_build_object('durum', 'reddedildi', 'kad', b.kad, 'sonradan', true, 'sonuc', sonuc);
end $$;
revoke all on function oyun_yonetim.kayit_sonradan_karar(oyun.profiller, oyun_yonetim.kayit_basvurulari, boolean, text) from public, anon, authenticated;

-- Bekleyen başvuruda ad reddi: karakter geçici adla açılır, oyuncu oyuna girer (mükerrer / cihaz uyarılı başvurular eskisi gibi reddedilir).
create or replace function oyun_yonetim.kayit_ad_red_kabul(p oyun.profiller, b oyun_yonetim.kayit_basvurulari, p_neden text)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare t timestamptz := clock_timestamp(); n text := coalesce(nullif(left(btrim(coalesce(p_neden, '')), 300), ''), 'Ad soyad ya da kullanıcı adı uygun bulunmadı.'); k text := b.kad; sonuc text;
begin
  if not oyun_yonetim.ad_red_mi(n) or oyun.cihaz_mukerrer(b.user_id) is not null then return null; end if;
  begin
    perform set_config('oyun.cihaz_uyari_goruldu', '', true);
    perform oyun.cihaz_onay_kapi(p, b.user_id);
  exception when others then return null;   -- yasaklı cihaz / güçlü uyarı: eskisi gibi ret
  end;
  if k is null or exists (select 1 from oyun.profiller x where lower(x.kad) = lower(k) and x.id <> b.user_id) then
    k := 'oyuncu_' || (10000 + floor(random() * 89999))::int;
  end if;
  update oyun_yonetim.kayit_basvurulari set durum = 'onaylandi', karar_at = t, karar_veren = p.id, ret_neden = null,
         inceleme = 'ad_degisti', inceleyen = p.id, inceleme_at = t where user_id = b.user_id;
  insert into oyun.profiller (id, kad, il_id, il_at, olusturma, yonetici, ad_soyad)
    select b.user_id, k, b.il_id, t, t, false, b.ad_soyad where not exists (select 1 from oyun.profiller where id = b.user_id);
  sonuc := oyun_yonetim.ad_red_uygula(p, b.user_id, n, t);
  update oyun_yonetim.kayit_basvurulari set inceleme = 'ad_degisti_' || sonuc where user_id = b.user_id;
  insert into oyun_yonetim.kayit_karar_log (user_id, kad, ad_soyad, ad_norm, karar, neden, veren, zaman)
  values (b.user_id, b.kad, b.ad_soyad, oyun_yonetim.isim_norm(b.ad_soyad), 'ret', left('Ad değiştirilerek kabul: ' || n, 300), p.id, t);
  perform oyun.mod_log(p, 'kayit_ad_red_kabul', b.kad, coalesce(b.ad_soyad, '') || ' · ' || sonuc || ' · ' || n);
  return jsonb_build_object('durum', 'onaylandi', 'kad', k, 'ad_degisti', true, 'sonuc', sonuc);
end $$;
revoke all on function oyun_yonetim.kayit_ad_red_kabul(oyun.profiller, oyun_yonetim.kayit_basvurulari, text) from public, anon, authenticated;

select oyun._yama('public.admin_kayit_karar2(uuid,boolean,text)',
  $a$  if b.durum='onaylandi' then raise exception 'Başvuru zaten onaylanmış.'; end if;$a$,
  $b$  if b.durum='onaylandi' then raise exception 'Başvuru zaten onaylanmış.'; end if;
  /*ad_red_kabul*/ if not p_onay and b.durum = 'beklemede' then
    declare r jsonb; begin
      r := oyun_yonetim.kayit_ad_red_kabul(p, b, p_neden);
      if r is not null then return r; end if;
    end;
  end if;$b$,
  '/*ad_red_kabul*/', true);
