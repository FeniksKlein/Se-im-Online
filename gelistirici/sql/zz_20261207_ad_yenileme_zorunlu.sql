-- 07.12.2026 · AD SOYADI REDDEDİLEN OYUNCU YENİ AD YAZMADAN OYNAYAMAZ (Ercan / halilmutlu: "isim değiştir demiş, buna rağmen isimsiz oynuyor")
-- 04.12 kararı sürer: hesap engellenmez, para/ilerleme durur, yeni ad ücretsizdir. Değişen: ad soyad yazılana kadar oyun açılmaz.
--   · Mağazadaki uygulama durum() yanıtına göre zaten var olan "farklı bir ad soyad yaz" ekranını açar; güncelleme gerekmez.
--   · Yeni ad yazılınca oyuncu hemen kaldığı yerden devam eder; yeni ad Kayıt masasına yeniden inceleme kartı olarak düşer.
--   · Moderatör oyuncu dosyasından ad soyadı silerse de aynı kapı çalışır; moderatör ad yazarsa kapı kendiliğinden kalkar.
--   · Adı hiç reddedilmemiş, baştan ad soyadsız eski hesaplara dokunmaz.
-- zz_20261204_yeni_oyuncu_kararlar'dan SONRA.

alter table oyun_yonetim.kayit_basvurulari
  add column if not exists ad_bekliyor boolean not null default false,
  add column if not exists ad_bekliyor_neden text;

-- Ad soyad herhangi bir yoldan yazılınca kapı kalkar.
create or replace function oyun_yonetim.ad_bekliyor_kaldir_tg()
returns trigger language plpgsql security definer set search_path to '' as $$
begin
  update oyun_yonetim.kayit_basvurulari set ad_bekliyor = false, ad_bekliyor_neden = null where user_id = new.id and ad_bekliyor;
  return null;
end $$;
revoke all on function oyun_yonetim.ad_bekliyor_kaldir_tg() from public, anon, authenticated;
drop trigger if exists ad_bekliyor_kaldir on oyun.profiller;
create trigger ad_bekliyor_kaldir after update of ad_soyad on oyun.profiller
  for each row when (nullif(btrim(new.ad_soyad), '') is not null and new.ad_soyad is distinct from old.ad_soyad)
  execute function oyun_yonetim.ad_bekliyor_kaldir_tg();

create or replace function oyun_yonetim.ad_bekliyor_koy(u uuid, p_neden text)
returns void language sql security definer set search_path to '' as $$
  update oyun_yonetim.kayit_basvurulari b set ad_bekliyor = true, ad_bekliyor_neden = left(p_neden, 300)
   where b.user_id = u and exists (select 1 from oyun.profiller p where p.id = u and p.ad_soyad is null and not coalesce(p.yonetici, false))
$$;
revoke all on function oyun_yonetim.ad_bekliyor_koy(uuid, text) from public, anon, authenticated;

-- Yeni adı yazar; kullanıcı adı da reddedildiyse (oyuncu_NNNNN) aynı formdan yenisi alınır.
create or replace function oyun_yonetim.ad_bekleyen_tamamla(u uuid, p_kad text, p_ad text)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare a text := oyun_yonetim.ad_soyad_kontrol(p_ad); k text := btrim(coalesce(p_kad, '')); p oyun.profiller; t timestamptz := clock_timestamp();
begin
  select * into p from oyun.profiller where id = u for update;
  if p.id is null then raise exception 'Profil bulunamadı.'; end if;
  if p.yasakli and (p.engel_bitis is null or p.engel_bitis > oyun.simdi()) then raise exception '%', oyun.engel_mesaji(p); end if;
  if oyun_yonetim.isim_uyari(a) is not null then
    raise exception 'Gerçek siyasetçi ya da kamuoyunca bilinen kişi adı kullanılamaz. Farklı bir ad soyad yaz.';
  end if;
  if oyun.kufurlu(a) then raise exception 'Ad soyad uygunsuz kelime içeremez.'; end if;
  if exists (select 1 from oyun_yonetim.kayit_karar_log l where l.user_id = u and l.karar = 'ret' and l.ad_norm = oyun_yonetim.isim_norm(a)
              and l.neden !~* 'kullanıcı adı') then
    raise exception 'Bu ad soyad daha önce reddedildi. Farklı bir ad soyad yazmalısın.';
  end if;
  update oyun.profiller set ad_soyad = a where id = u;
  -- Yeni ad yeniden incelenir (Kayıt masasında "ön onaylı" kart). Uygun değilse aynı yol baştan işler.
  update oyun_yonetim.kayit_basvurulari
     set ad_soyad = a, ad_bekliyor = false, ad_bekliyor_neden = null, otomatik = true,
         basvuru_at = coalesce(basvuru_at, t), karar_at = t, inceleme = null, inceleyen = null, inceleme_at = null
   where user_id = u;
  if p.kad ~ '^oyuncu_[0-9]{5}$' and k <> '' and lower(k) <> lower(p.kad)
     and exists (select 1 from oyun.magaza_jeton j where j.user_id = u and j.kod = 'ad_degis' and j.adet > 0) then
    perform public.kad_degistir(k);   -- hata verirse ad da yazılmaz; oyuncu mesajı görüp düzeltir
    update oyun_yonetim.kayit_basvurulari set kad = k where user_id = u;
  end if;
  return jsonb_build_object('tamam', true, 'durum', 'onaylandi', 'ad_yenilendi', true, 'ad_soyad', a);
end $$;
revoke all on function oyun_yonetim.ad_bekleyen_tamamla(uuid, text, text) from public, anon, authenticated;

/* ---------- Kapı ---------- */
create or replace function oyun.ben()
returns uuid language plpgsql stable set search_path to '' as $$
DECLARE u uuid := auth.uid(); v text; ab boolean;
BEGIN
  IF u IS NULL THEN RAISE EXCEPTION 'Giriş yapmalısın.'; END IF;
  SELECT durum, ad_bekliyor INTO v, ab FROM oyun_yonetim.kayit_basvurulari WHERE user_id=u;
  IF v='reddedildi' THEN RAISE EXCEPTION 'Oyuna katılım başvurun yönetici tarafından reddedildi.'; END IF;
  IF v='beklemede' THEN RAISE EXCEPTION 'Oyuna katılım için yönetici onayı gerekiyor.'; END IF;
  IF ab AND coalesce(current_setting('oyun.ad_muaf', true), '') <> '1' THEN
    RAISE EXCEPTION 'Ad soyadın uygun bulunmadı. Devam etmek için uygulamayı kapatıp yeniden aç ve yeni bir ad soyad yaz; hesabın ve paran duruyor.';
  END IF;
  RETURN u;
END $$;

select oyun._yama('public.durum()',
  $a$  if not p.yonetici and oyun.bakim_acik() then raise exception '%', oyun.bakim_mesaji(); end if;$a$,
  $b$  if not p.yonetici and oyun.bakim_acik() then raise exception '%', oyun.bakim_mesaji(); end if;
  /*ad_bekliyor*/ if exists (select 1 from oyun_yonetim.kayit_basvurulari b where b.user_id = u and b.ad_bekliyor) then
    return jsonb_build_object('simdi', t, 'profil', null, 'kayit_durumu', 'reddedildi', 'kayit_basvuru_at', t, 'ad_bekliyor', true);
  end if;$b$,
  '/*ad_bekliyor*/', true);

select oyun._yama('public.kayit_durumum()',
  $a$  return jsonb_build_object('gerekli',true,'durum',b.durum,$a$,
  $b$  /*ad_bekliyor*/ if b.ad_bekliyor then
    return jsonb_build_object('gerekli',true,'durum','reddedildi','ad_bekliyor',true,
      'kad',(select p.kad from oyun.profiller p where p.id=u),'il_id',(select p.il_id from oyun.profiller p where p.id=u),
      'basvuru_at',b.basvuru_at,'karar_at',b.karar_at,'red_sayisi',b.red_sayisi,
      'ret_neden',rtrim(coalesce(b.ad_bekliyor_neden,'Ad soyadın uygun bulunmadı'),'. ')||'. Hesabın, paran ve ilerlemen duruyor: yeni bir ad soyad yazınca kaldığın yerden hemen devam edersin (ücretsiz).',
      'reddedilen_isimler',coalesce((select jsonb_agg(distinct l.ad_soyad) from oyun_yonetim.kayit_karar_log l where l.user_id=u and l.karar='ret' and l.ad_soyad is not null and l.neden !~* 'kullanıcı adı'),'[]'::jsonb));
  end if;
  return jsonb_build_object('gerekli',true,'durum',b.durum,$b$,
  '/*ad_bekliyor*/', true);

-- Cihaz/başvuru kapılarından önce: bu yeni hesap değil, var olan oyuncunun ad yenilemesidir (cihaz yasağına durum() bakar).
select oyun._yama('public.kayit_basvuru_gonder(text,integer,text)',
  $a$  /* cihaz_yasak */ perform oyun.cihaz_basvuru_kapi(u);$a$,
  $b$  /*ad_bekliyor*/ if exists (select 1 from oyun_yonetim.kayit_basvurulari x where x.user_id = u and x.ad_bekliyor) then
    return oyun_yonetim.ad_bekleyen_tamamla(u, p_kad, p_ad_soyad);
  end if;
  /* cihaz_yasak */ perform oyun.cihaz_basvuru_kapi(u);$b$,
  '/*ad_bekliyor*/', true);

-- Oyun açıkken reddedilen oyuncu Profilim'deki "Ad soyad ekle" ile de düzeltebilir; hesap silme de kapıya takılmaz.
select oyun._yama('public.ad_soyad_belirle(text)',
  $a$declare p oyun.profiller := oyun.profilim();$a$,
  $b$declare /*ad_bekliyor*/ muaf text := set_config('oyun.ad_muaf', '1', true); p oyun.profiller := oyun.profilim();$b$,
  '/*ad_bekliyor*/', true);
select oyun._yama('public.ad_soyad_belirle(text)',
  $a$  if p.id is null then raise exception 'Giriş yapmalısın.'; end if;$a$,
  $b$  if p.id is null then raise exception 'Giriş yapmalısın.'; end if;
  /*ad_tamamla*/ if exists (select 1 from oyun_yonetim.kayit_basvurulari x where x.user_id = p.id and x.ad_bekliyor) then
    return oyun_yonetim.ad_bekleyen_tamamla(p.id, null, p_ad_soyad);
  end if;$b$,
  '/*ad_tamamla*/', true);
select oyun._yama('public.hesabimi_sil()',
  $a$declare u uuid := oyun.ben();$a$,
  $b$declare /*ad_bekliyor*/ muaf text := set_config('oyun.ad_muaf', '1', true); u uuid := oyun.ben();$b$,
  '/*ad_bekliyor*/', true);

/* ---------- Kapıyı koyan yerler ---------- */
select oyun._yama('oyun_yonetim.ad_red_uygula(oyun.profiller,uuid,text,timestamp with time zone)',
  $a$  if ad_sorun then update oyun.profiller set ad_soyad = null where id = u; end if;$a$,
  $b$  if ad_sorun then update oyun.profiller set ad_soyad = null where id = u; /*ad_bekliyor*/ perform oyun_yonetim.ad_bekliyor_koy(u, n); end if;$b$,
  '/*ad_bekliyor*/', true);
select oyun._yama('oyun_yonetim.ad_red_uygula(oyun.profiller,uuid,text,timestamp with time zone)',
  $a$  perform oyun.bildir(u, m, t + interval '3 seconds');$a$,
  $b$  /*ad_metin*/ if ad_sorun then
    m := format('%s oyun kurallarına uygun bulunmadı (%s). Hesabın ve paran duruyor; oyuna devam etmek için uygulamayı yeniden aç ve çıkan ekranda yeni bir ad soyad%s yaz (ücretsiz). Gerçek siyasetçi ve kamuoyunca bilinen kişi adları kullanılamaz.',
      case when kad_sorun then 'Ad soyadın ve kullanıcı adın' else 'Ad soyadın' end, rtrim(n, '. '), case when kad_sorun then ' ve kullanıcı adı' else '' end);
  end if;
  perform oyun.bildir(u, m, t + interval '3 seconds');$b$,
  '/*ad_metin*/', true);
select oyun._yama('public.yk_ad_soyad_degistir(text,text)',
  $a$  update oyun.profiller set ad_soyad=a where id=h.id;$a$,
  $b$  update oyun.profiller set ad_soyad=a where id=h.id;
  /*ad_bekliyor*/ if a is null then perform oyun_yonetim.ad_bekliyor_koy(h.id, 'Ad soyadın moderatör tarafından kaldırıldı.'); end if;$b$,
  '/*ad_bekliyor*/', true);

-- Daha önce adı reddedilip hâlâ adsız oynayanlar da bir sonraki açılışta yeni ad yazar.
update oyun_yonetim.kayit_basvurulari b
   set ad_bekliyor = true,
       ad_bekliyor_neden = coalesce((select regexp_replace(l.neden, '^(Sonradan inceleme|Ad değiştirilerek kabul): ', '')
                                       from oyun_yonetim.kayit_karar_log l where l.user_id = b.user_id and l.karar = 'ret' order by l.zaman desc limit 1), 'Ad soyadın uygun bulunmadı.')
  from oyun.profiller p
 where p.id = b.user_id and p.ad_soyad is null and not coalesce(p.yonetici, false) and b.inceleme like 'ad_degisti_ad%' and not b.ad_bekliyor;
