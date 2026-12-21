-- 21.12.2026 · Ad soyad / kullanıcı adı reddi: hedef açıkça seçilir, oyuncu düzeltene kadar oyunda işlem yapamaz.
-- Olay: "ecep ayyip rdoğan" adlı hesap otomatik ön onayla girdi; moderatör sonradan incelemede "Kullanıcı adı uygunsuz"
--       gerekçesini seçince yalnız kullanıcı adı sıfırlandı, sorunlu ad soyad yerinde kaldı.
-- Ercan'ın kuralı: (1) ret hem ad soyaddan hem kullanıcı adından ayrı ayrı verilebilsin; (2) moderatörlerde kullanıcı adı gibi
--   ad soyad değiştirme ekranı da olsun; (3) ad ya da kullanıcı adı reddedilen oyuncuya düzeltme uyarısı gitsin, ret anından
--   itibaren düzeltene kadar hiçbir işlem yapamasın.
-- Oyuncu verisi: yalnız yeni sütunlar (varsayılan değerli) eklenir; mevcut satırlar değişmez.

alter table oyun_yonetim.kayit_basvurulari add column if not exists kad_bekliyor boolean not null default false;
alter table oyun_yonetim.kayit_karar_log add column if not exists hedef text;   -- 'ad' | 'kad' | 'ad_kad' (ret satırlarında)

-- Kayıtta kimin neyi reddedildiğini okuyan tek ifade (eski satırlarda hedef boş: gerekçe metninden çıkarılır).
create or replace function oyun_yonetim.ret_hedef(p_hedef text, p_neden text) returns text
language sql immutable set search_path to '' as $$
  select coalesce(p_hedef, case when coalesce(p_neden, '') ~* 'kullanıcı adı|nick' then 'kad' else 'ad' end)
$$;

-- Yasaklı isim listesindeki bir ada "harf eksilterek / ekleyerek / değiştirerek" benzeyen adlar (ör. "ecep ayyip rdoğan").
-- Tam eşleşmeyi isim_uyari yakalar; bu fonksiyon yalnız otomatik ön onayı durdurur ve moderatöre uyarı gösterir.
create or replace function oyun_yonetim.isim_benzer(p_ad text) returns text
language sql stable set search_path to '' as $$
  with n as (select string_to_array(oyun_yonetim.isim_norm(p_ad), ' ') w)
  select string_agg(y.ad, ', ')
    from oyun_yonetim.yasak_isim y, n
   where array_length(string_to_array(y.ad_norm, ' '), 1) >= 2
     and (select bool_and(exists (
            select 1 from unnest(n.w) x
             where x = yw
                or (char_length(yw) >= 4 and char_length(x) = char_length(yw) - 1
                    and exists (select 1 from generate_series(1, char_length(yw)) i where overlay(yw placing '' from i for 1) = x))
                or (char_length(yw) >= 4 and char_length(x) = char_length(yw) + 1
                    and exists (select 1 from generate_series(1, char_length(x)) i where overlay(x placing '' from i for 1) = yw))
                or (char_length(yw) >= 5 and char_length(x) = char_length(yw)
                    and (select count(*) from generate_series(1, char_length(yw)) i where substr(x, i, 1) <> substr(yw, i, 1)) = 1)))
            from unnest(string_to_array(y.ad_norm, ' ')) yw)
$$;

-- Ad soyad yazılınca kilit kalkar; ama kullanıcı adı da bekleniyorsa kilit sürer.
create or replace function oyun_yonetim.ad_bekliyor_kaldir_tg() returns trigger
language plpgsql security definer set search_path to '' as $function$
begin
  update oyun_yonetim.kayit_basvurulari
     set ad_bekliyor = kad_bekliyor, ad_bekliyor_neden = case when kad_bekliyor then ad_bekliyor_neden end
   where user_id = new.id and ad_bekliyor;
  return null;
end $function$;

-- Kilitli oyuncuya gösterilen genel mesaj (ad soyad ya da kullanıcı adı).
create or replace function oyun.ben() returns uuid
language plpgsql stable set search_path to '' as $function$
DECLARE u uuid := auth.uid(); v text; ab boolean;
BEGIN
  IF u IS NULL THEN RAISE EXCEPTION 'Giriş yapmalısın.'; END IF;
  SELECT durum, ad_bekliyor INTO v, ab FROM oyun_yonetim.kayit_basvurulari WHERE user_id=u;
  IF v='reddedildi' THEN RAISE EXCEPTION 'Oyuna katılım başvurun yönetici tarafından reddedildi.'; END IF;
  IF v='beklemede' THEN RAISE EXCEPTION 'Oyuna katılım için yönetici onayı gerekiyor.'; END IF;
  IF ab AND coalesce(current_setting('oyun.ad_muaf', true), '') <> '1' THEN
    RAISE EXCEPTION 'Ad soyadın ya da kullanıcı adın uygun bulunmadı. Devam etmek için uygulamayı kapatıp yeniden aç ve çıkan ekranda düzelt; hesabın ve paran duruyor.';
  END IF;
  RETURN u;
END $function$;

-- Reddi uygular. Hedef: oturum ayarı oyun.ad_red_hedef ('ad' | 'kad' | 'ad_kad'); yoksa gerekçe metninden çıkarılır.
-- Her iki durumda da oyuncu düzeltene kadar kilitlenir (ad_bekliyor = oyun kapısı, kad_bekliyor = kullanıcı adı da isteniyor).
create or replace function oyun_yonetim.ad_red_uygula(p oyun.profiller, u uuid, p_neden text, t timestamp with time zone) returns text
language plpgsql security definer set search_path to '' as $function$
declare n text := coalesce(nullif(left(btrim(coalesce(p_neden, '')), 300), ''), 'Ad soyad ya da kullanıcı adı uygun bulunmadı.');
  hedef text := nullif(current_setting('oyun.ad_red_hedef', true), '');
  h oyun.profiller; kad_sorun boolean; ad_sorun boolean; y text; m text;
begin
  select * into h from oyun.profiller where id = u for update;
  if h.id is null then raise exception 'Oyuncu bulunamadı.'; end if;
  if hedef in ('ad', 'kad', 'ad_kad') then
    ad_sorun := hedef in ('ad', 'ad_kad'); kad_sorun := hedef in ('kad', 'ad_kad');
  else
    kad_sorun := n ~* 'kullanıcı adı|nick';
    ad_sorun := n ~* 'ad soyad|ad ve soyad|soyad|isim|siyasetçi|bilinen|gerçekçi' or not kad_sorun;
    -- Güvenlik ağı: moderatör yalnız kullanıcı adını işaretlese de ad soyad bilinen bir kişiye (benziyor) ise o da sıfırlanır.
    if not ad_sorun and h.ad_soyad is not null
       and (oyun_yonetim.isim_uyari(h.ad_soyad) is not null or oyun_yonetim.isim_benzer(h.ad_soyad) is not null) then ad_sorun := true; end if;
  end if;
  -- Eski hesaplarda başvuru satırı olmayabilir; kilit bu tabloda tutulduğu için satır açılır.
  insert into oyun_yonetim.kayit_basvurulari (user_id, kad, il_id, durum, olusturma, basvuru_at, karar_at, ad_soyad, otomatik)
  values (u, h.kad, h.il_id, 'onaylandi', h.olusturma, h.olusturma, h.olusturma, h.ad_soyad, false)
  on conflict (user_id) do nothing;
  if ad_sorun then update oyun.profiller set ad_soyad = null where id = u; end if;
  if kad_sorun then
    loop
      y := 'oyuncu_' || (10000 + floor(random() * 89999))::int;
      exit when not exists (select 1 from oyun.profiller x where lower(x.kad) = y)
            and not exists (select 1 from oyun_yonetim.kayit_basvurulari x where lower(x.kad) = y);
    end loop;
    update oyun.profiller set kad = y where id = u;
    update oyun_yonetim.kayit_basvurulari set kad = y where user_id = u;
    insert into oyun.kad_gecmis (user_id, eski, yeni, zaman) values (u, h.kad, y, t);
  end if;
  if not coalesce(h.yonetici, false) then
    update oyun_yonetim.kayit_basvurulari
       set ad_bekliyor = true, kad_bekliyor = kad_bekliyor or kad_sorun, ad_bekliyor_neden = left(n, 300)
     where user_id = u;
  end if;
  m := format('%s oyun kurallarına uygun bulunmadı (%s). Hesabın, paran ve ilerlemen duruyor; ancak düzeltene kadar oyunda işlem yapamazsın. Uygulamayı kapatıp yeniden aç ve çıkan ekranda yeni %s yaz (ücretsiz). Gerçek siyasetçi ve kamuoyunca bilinen kişi adları kullanılamaz.',
         case when ad_sorun and kad_sorun then 'Ad soyadın ve kullanıcı adın' when kad_sorun then 'Kullanıcı adın' else 'Ad soyadın' end, rtrim(n, '. '),
         case when ad_sorun and kad_sorun then 'bir ad soyad ve kullanıcı adı' when kad_sorun then 'bir kullanıcı adı' else 'bir ad soyad' end);
  perform oyun.bildir(u, m, t + interval '3 seconds');
  begin perform oyun.yo_push(u, 'ad_red_' || extract(epoch from t)::bigint,
          case when kad_sorun and not ad_sorun then 'Kullanıcı adını değiştirmen gerekiyor' else 'Adını değiştirmen gerekiyor' end,
          left(m, 180), '{"ekran":"bildirim"}'::jsonb, false);
  exception when others then null; end;
  return case when ad_sorun and kad_sorun then 'ad_kad' when kad_sorun then 'kad' else 'ad' end;
end $function$;

-- Kilitli oyuncu düzeltmeyi gönderir (kayıt ekranı: kullanıcı adı + ad soyad). Reddedilen ne ise o istenir.
create or replace function oyun_yonetim.ad_bekleyen_tamamla(u uuid, p_kad text, p_ad text) returns jsonb
language plpgsql security definer set search_path to '' as $function$
declare a text; k text := btrim(coalesce(p_kad, '')); p oyun.profiller; b oyun_yonetim.kayit_basvurulari;
  t timestamptz := clock_timestamp(); ad_gerek boolean; kad_gerek boolean; kad_degisti boolean := false;
begin
  select * into p from oyun.profiller where id = u for update;
  if p.id is null then raise exception 'Profil bulunamadı.'; end if;
  if p.yasakli and (p.engel_bitis is null or p.engel_bitis > oyun.simdi()) then raise exception '%', oyun.engel_mesaji(p); end if;
  select * into b from oyun_yonetim.kayit_basvurulari where user_id = u for update;
  ad_gerek := nullif(btrim(coalesce(p.ad_soyad, '')), '') is null;
  kad_gerek := coalesce(b.kad_bekliyor, false);
  if ad_gerek then
    a := oyun_yonetim.ad_soyad_kontrol(p_ad);
    if oyun_yonetim.isim_uyari(a) is not null then
      raise exception 'Gerçek siyasetçi ya da kamuoyunca bilinen kişi adı kullanılamaz. Farklı bir ad soyad yaz.';
    end if;
    if oyun.kufurlu(a) then raise exception 'Ad soyad uygunsuz kelime içeremez.'; end if;
    if exists (select 1 from oyun_yonetim.kayit_karar_log l where l.user_id = u and l.karar = 'ret' and l.ad_norm = oyun_yonetim.isim_norm(a)
                and oyun_yonetim.ret_hedef(l.hedef, l.neden) in ('ad', 'ad_kad')) then
      raise exception 'Bu ad soyad daha önce reddedildi. Farklı bir ad soyad yazmalısın.';
    end if;
  else
    a := p.ad_soyad;   -- yalnız kullanıcı adı reddedildi: ad soyad aynı kalır, kutuya ne yazıldığına bakılmaz
  end if;
  if kad_gerek then
    if k = '' or lower(k) = lower(p.kad) or k ~* '^oyuncu_[0-9]{5}$' then
      raise exception 'Kullanıcı adın uygun bulunmadı; "Kullanıcı adı" kutusuna yeni bir kullanıcı adı yaz.';
    end if;
    begin
      if k !~ '^[A-Za-z0-9_çğıöşüÇĞİÖŞÜ]{3,20}$' then raise exception 'Kullanıcı adı 3-20 karakter olmalı; yalnızca harf, rakam ve _ kullanılabilir.'; end if;
      if oyun.yasakli_kad(k) or oyun.bolucu(k) or oyun.kufurlu(k) then raise exception 'Bu kullanıcı adı kullanılamaz.'; end if;
      if exists (select 1 from oyun_yonetim.kayit_karar_log l where l.user_id = u and l.karar = 'ret' and lower(l.kad) = lower(k)
                  and oyun_yonetim.ret_hedef(l.hedef, l.neden) in ('kad', 'ad_kad')) then
        raise exception 'Bu kullanıcı adı daha önce reddedildi. Farklı bir kullanıcı adı yazmalısın.';
      end if;
      if exists (select 1 from oyun.profiller x where lower(x.kad) = lower(k) and x.id <> u)
         or exists (select 1 from oyun_yonetim.kayit_basvurulari x where x.user_id <> u and lower(x.kad) = lower(k) and x.durum in ('beklemede', 'onaylandi')) then
        raise exception 'Bu kullanıcı adı alınmış.';
      end if;
      if exists (select 1 from oyun.kad_gecmis g where lower(g.eski) = lower(k) and g.user_id <> u and g.zaman > oyun.simdi() - interval '30 days') then
        raise exception 'Bu ad yakın zamanda başka bir oyuncu tarafından bırakıldı; 30 gün dolmadan alınamaz.';
      end if;
      update oyun.profiller set kad = k where id = u;
      insert into oyun.kad_gecmis (user_id, eski, yeni, zaman) values (u, p.kad, k, oyun.simdi());
      kad_degisti := true;
    end;
  end if;
  if ad_gerek then update oyun.profiller set ad_soyad = a where id = u; end if;
  -- Yeni ad / kullanıcı adı yeniden incelenir (Kayıt masasında "ön onaylı" kart). Uygun değilse aynı yol baştan işler.
  update oyun_yonetim.kayit_basvurulari
     set ad_soyad = a, kad = case when kad_degisti then k else kad end,
         ad_bekliyor = false, kad_bekliyor = false, ad_bekliyor_neden = null, otomatik = true,
         basvuru_at = coalesce(basvuru_at, t), karar_at = t, inceleme = null, inceleyen = null, inceleme_at = null
   where user_id = u;
  -- Eski yol: yalnız ad reddedilmiş ve kullanıcı adı geçici (oyuncu_12345) kalmışsa, ücretsiz hakkıyla onu da değiştirebilir.
  if not kad_gerek and p.kad ~ '^oyuncu_[0-9]{5}$' and k <> '' and lower(k) <> lower(p.kad)
     and exists (select 1 from oyun.magaza_jeton j where j.user_id = u and j.kod = 'ad_degis' and j.adet > 0) then
    perform public.kad_degistir(k);   -- hata verirse ad da yazılmaz; oyuncu mesajı görüp düzeltir
    update oyun_yonetim.kayit_basvurulari set kad = k where user_id = u;
  end if;
  return jsonb_build_object('tamam', true, 'durum', 'onaylandi', 'ad_yenilendi', ad_gerek, 'kad_yenilendi', kad_degisti, 'ad_soyad', a);
end $function$;

-- Oyuncunun kayıt/düzeltme ekranı bilgisi.
create or replace function public.kayit_durumum() returns jsonb
language plpgsql stable security definer set search_path to '' as $function$
declare u uuid := auth.uid(); b oyun_yonetim.kayit_basvurulari; p oyun.profiller; ad_gerek boolean; n text;
begin
  if u is null then raise exception 'Önce giriş yap.'; end if;
  select * into b from oyun_yonetim.kayit_basvurulari where user_id=u;
  if b.user_id is null then return jsonb_build_object('gerekli',false); end if;
  /*ad_bekliyor*/ if b.ad_bekliyor then
    select * into p from oyun.profiller where id = u;
    ad_gerek := nullif(btrim(coalesce(p.ad_soyad, '')), '') is null;
    n := rtrim(coalesce(b.ad_bekliyor_neden, 'Ad soyadın ya da kullanıcı adın uygun bulunmadı'), '. ') || '. Hesabın, paran ve ilerlemen duruyor: '
      || case when ad_gerek and b.kad_bekliyor then 'yeni bir ad soyad ve kullanıcı adı yazınca'
              when b.kad_bekliyor then 'yeni bir kullanıcı adı yazınca (ad soyadın aynı kalır)'
              else 'yeni bir ad soyad yazınca' end
      || ' kaldığın yerden hemen devam edersin (ücretsiz). Düzeltene kadar oyunda işlem yapamazsın.';
    return jsonb_build_object('gerekli',true,'durum','reddedildi','ad_bekliyor',true,
      'ad_gerek',ad_gerek,'kad_bekliyor',b.kad_bekliyor,'ad_soyad',p.ad_soyad,
      'kad',p.kad,'il_id',p.il_id,
      'basvuru_at',b.basvuru_at,'karar_at',b.karar_at,'red_sayisi',b.red_sayisi,
      'ret_neden',n,
      'reddedilen_isimler',coalesce((select jsonb_agg(distinct l.ad_soyad) from oyun_yonetim.kayit_karar_log l where l.user_id=u and l.karar='ret' and l.ad_soyad is not null
                                       and oyun_yonetim.ret_hedef(l.hedef, l.neden) in ('ad','ad_kad')),'[]'::jsonb),
      'reddedilen_kadlar',coalesce((select jsonb_agg(distinct l.kad) from oyun_yonetim.kayit_karar_log l where l.user_id=u and l.karar='ret' and l.kad is not null
                                       and l.hedef in ('kad','ad_kad')),'[]'::jsonb));
  end if;
  return jsonb_build_object('gerekli',true,'durum',b.durum,'kad',b.kad,'il_id',b.il_id,'ad_soyad',b.ad_soyad,
    'basvuru_at',b.basvuru_at,'karar_at',b.karar_at,'ret_neden',b.ret_neden,'red_sayisi',b.red_sayisi,
    'reddedilen_isimler',coalesce((select jsonb_agg(distinct l.ad_soyad) from oyun_yonetim.kayit_karar_log l where l.user_id=u and l.karar='ret' and l.ad_soyad is not null),'[]'::jsonb));
end $function$;

-- Kayıt masası: ret kaydına hedef yazılır.
create or replace function oyun_yonetim.kayit_sonradan_karar(p oyun.profiller, b oyun_yonetim.kayit_basvurulari, p_onay boolean, p_neden text) returns jsonb
language plpgsql security definer set search_path to '' as $function$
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
  insert into oyun_yonetim.kayit_karar_log (user_id, kad, ad_soyad, ad_norm, karar, neden, veren, zaman, hedef)
  values (b.user_id, h.kad, h.ad_soyad, oyun_yonetim.isim_norm(h.ad_soyad), 'ret', left('Sonradan inceleme: ' || n, 300), p.id, t,
          case when sonuc like 'ad_degisti_%' then substr(sonuc, 12) end);
  perform oyun.mod_log(p, 'kayit_inceleme_ret', h.kad, coalesce(h.ad_soyad, '') || ' · ' || sonuc || ' · ' || n);
  return jsonb_build_object('durum', 'reddedildi', 'kad', h.kad, 'sonradan', true, 'sonuc', sonuc);
end $function$;

create or replace function oyun_yonetim.kayit_ad_red_kabul(p oyun.profiller, b oyun_yonetim.kayit_basvurulari, p_neden text) returns jsonb
language plpgsql security definer set search_path to '' as $function$
declare t timestamptz := clock_timestamp(); n text := coalesce(nullif(left(btrim(coalesce(p_neden, '')), 300), ''), 'Ad soyad ya da kullanıcı adı uygun bulunmadı.'); k text := b.kad; sonuc text;
begin
  if not oyun_yonetim.ad_red_mi(n) or oyun.cihaz_mukerrer(b.user_id) is not null then return null; end if;
  begin
    perform set_config('oyun.cihaz_uyari_goruldu', '', true);
    perform oyun.cihaz_onay_kapi(p, b.user_id);
  exception when others then return null;
  end;
  if k is null or oyun.bolucu(k) /*YASAKLI_AD*/ or exists (select 1 from oyun.profiller x where lower(x.kad) = lower(k) and x.id <> b.user_id) then
    k := 'oyuncu_' || (10000 + floor(random() * 89999))::int;
  end if;
  update oyun_yonetim.kayit_basvurulari set durum = 'onaylandi', karar_at = t, karar_veren = p.id, ret_neden = null,
         inceleme = 'ad_degisti', inceleyen = p.id, inceleme_at = t where user_id = b.user_id;
  insert into oyun.profiller (id, kad, il_id, il_at, olusturma, yonetici, ad_soyad)
    select b.user_id, k, b.il_id, t, t, false, case when oyun.bolucu(b.ad_soyad) then null else b.ad_soyad end where not exists (select 1 from oyun.profiller where id = b.user_id);
  sonuc := oyun_yonetim.ad_red_uygula(p, b.user_id, n, t);
  update oyun_yonetim.kayit_basvurulari set inceleme = 'ad_degisti_' || sonuc where user_id = b.user_id;
  insert into oyun_yonetim.kayit_karar_log (user_id, kad, ad_soyad, ad_norm, karar, neden, veren, zaman, hedef)
  values (b.user_id, b.kad, b.ad_soyad, oyun_yonetim.isim_norm(b.ad_soyad), 'ret', left('Ad değiştirilerek kabul: ' || n, 300), p.id, t, sonuc);
  perform oyun.mod_log(p, 'kayit_ad_red_kabul', b.kad, coalesce(b.ad_soyad, '') || ' · ' || sonuc || ' · ' || n);
  return jsonb_build_object('durum', 'onaylandi', 'kad', k, 'ad_degisti', true, 'sonuc', sonuc);
end $function$;

-- Kayıt masası kararı, hedef açıkça seçilerek: p_hedef 'ad' | 'kad' | 'ad_kad' (mükerrer hesap ve kabulde boş).
create or replace function public.mod_kayit_karar_hedef(p_user uuid, p_onay boolean, p_neden text default null, p_hedef text default null, p_uyari_goruldu boolean default false) returns jsonb
language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller := oyun_yonetim.kayit_yetkili(); h text := nullif(btrim(coalesce(p_hedef, '')), ''); n text := nullif(btrim(coalesce(p_neden, '')), ''); r jsonb;
begin
  if h is not null and h not in ('ad', 'kad', 'ad_kad') then raise exception 'Neyin reddedildiğini seç: ad soyad, kullanıcı adı ya da ikisi.'; end if;
  if p_onay then h := null; end if;
  if h is not null then
    n := case h when 'ad' then 'Ad soyad uygun değil' when 'kad' then 'Kullanıcı adı uygun değil' else 'Ad soyad ve kullanıcı adı uygun değil' end
         || coalesce(': ' || n, '.');
  end if;
  perform set_config('oyun.ad_red_hedef', coalesce(h, ''), true);
  perform set_config('oyun.cihaz_uyari_goruldu', case when coalesce(p_uyari_goruldu, false) then 'evet' else '' end, true);
  r := public.admin_kayit_karar2(p_user, p_onay, n);
  perform set_config('oyun.ad_red_hedef', '', true);
  return r;
end $function$;

-- Moderatörün (hangi masada olursa olsun) ya da kurucunun ad / kullanıcı adı işlemleri.
create or replace function oyun_yonetim.mod_ad_yetkili(p_hedef uuid) returns oyun.profiller
language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller := oyun.profilim();
begin
  if not coalesce(p.yonetici, false) and not exists (select 1 from oyun.moderatorler m where m.user_id = p.id) then
    raise exception 'Bu ekran yalnızca oyun yöneticileri ve moderatörler içindir.';
  end if;
  if not coalesce(p.yonetici, false) and (exists (select 1 from oyun.profiller x where x.id = p_hedef and x.yonetici)
       or exists (select 1 from oyun.moderatorler m where m.user_id = p_hedef)) then
    raise exception 'Bu hesap oyun yönetiminden; adını yalnız oyunun yöneticisi değiştirebilir.';
  end if;
  return p;
end $function$;

-- Oyuncunun adını / kullanıcı adını reddet: oyuncu kendisi düzeltir, düzeltene kadar oyunda işlem yapamaz.
create or replace function public.mod_ad_reddet(p_kad text, p_hedef text, p_neden text) returns jsonb
language plpgsql security definer set search_path to '' as $function$
declare h oyun.profiller := oyun.profil_bul(p_kad); p oyun.profiller; t timestamptz := clock_timestamp(); n text := nullif(btrim(coalesce(p_neden, '')), ''); sonuc text;
begin
  if h.id is null then raise exception 'Oyuncu bulunamadı.'; end if;
  p := oyun_yonetim.mod_ad_yetkili(h.id);
  if p_hedef is null or p_hedef not in ('ad', 'kad', 'ad_kad') then raise exception 'Neyin reddedildiğini seç: ad soyad, kullanıcı adı ya da ikisi.'; end if;
  if n is null or char_length(n) < 5 then raise exception 'Kısa bir gerekçe yaz (oyuncu görür).'; end if;
  if coalesce(h.yonetici, false) then raise exception 'Oyun yöneticisinin adı reddedilemez.'; end if;
  n := case p_hedef when 'ad' then 'Ad soyad uygun değil' when 'kad' then 'Kullanıcı adı uygun değil' else 'Ad soyad ve kullanıcı adı uygun değil' end || ': ' || n;
  perform set_config('oyun.ad_red_hedef', p_hedef, true);
  sonuc := oyun_yonetim.ad_red_uygula(p, h.id, n, t);
  perform set_config('oyun.ad_red_hedef', '', true);
  update oyun_yonetim.kayit_basvurulari set inceleme = 'ad_degisti_' || sonuc, inceleyen = p.id, inceleme_at = t where user_id = h.id;
  insert into oyun_yonetim.kayit_karar_log (user_id, kad, ad_soyad, ad_norm, karar, neden, veren, zaman, hedef)
  values (h.id, h.kad, h.ad_soyad, oyun_yonetim.isim_norm(h.ad_soyad), 'ret', left('Moderatör reddi: ' || n, 300), p.id, t, sonuc);
  perform oyun.mod_log(p, 'ad_reddet', h.kad, coalesce(h.ad_soyad, '') || ' · ' || sonuc || ' · ' || n);
  return jsonb_build_object('tamam', true, 'sonuc', sonuc, 'kad', (select x.kad from oyun.profiller x where x.id = h.id));
end $function$;

-- Ad soyadı moderatör doğrudan değiştirir.
create or replace function public.mod_ad_soyad_degistir(p_kad text, p_ad_soyad text, p_gerekce text default null) returns jsonb
language plpgsql security definer set search_path to '' as $function$
declare h oyun.profiller := oyun.profil_bul(p_kad); p oyun.profiller; a text; t timestamptz := oyun.simdi();
begin
  if h.id is null then raise exception 'Oyuncu bulunamadı.'; end if;
  p := oyun_yonetim.mod_ad_yetkili(h.id);
  a := oyun_yonetim.ad_soyad_kontrol(p_ad_soyad);
  if oyun_yonetim.isim_uyari(a) is not null then raise exception 'Gerçek siyasetçi ya da kamuoyunca bilinen kişi adı yazılamaz.'; end if;
  if oyun.kufurlu(a) or oyun.bolucu(a) then raise exception 'Ad soyad uygunsuz kelime içeremez.'; end if;
  if h.ad_soyad is not null and lower(btrim(h.ad_soyad)) = lower(a) then raise exception 'Yeni ad soyad şimdikiyle aynı.'; end if;
  if exists (select 1 from oyun.profiller x where x.id <> h.id and lower(btrim(x.ad_soyad)) = lower(a)) then raise exception 'Bu ad soyadı başka bir oyuncu kullanıyor.'; end if;
  update oyun.profiller set ad_soyad = a where id = h.id;   -- tetikleyici: ad kilidi (kullanıcı adı beklenmiyorsa) kalkar
  update oyun_yonetim.kayit_basvurulari set ad_soyad = a where user_id = h.id;
  if h.ad_soyad is not null then insert into oyun.ad_soyad_gecmis (user_id, eski, yeni, zaman) values (h.id, h.ad_soyad, a, t); end if;
  perform oyun.bildir(h.id, format('Oyun yönetimi ad soyadını %s olarak değiştirdi.%s', a, coalesce(' Gerekçe: ' || nullif(btrim(p_gerekce), ''), '')), t);
  perform oyun.mod_log(p, 'ad_soyad', h.kad, coalesce(h.ad_soyad, '—') || ' → ' || a || coalesce(' · ' || nullif(btrim(p_gerekce), ''), ''));
  return jsonb_build_object('tamam', true, 'kad', h.kad, 'ad_soyad', a);
end $function$;

-- Kullanıcı adını moderatör doğrudan değiştirir.
create or replace function public.mod_kad_degistir(p_kad text, p_yeni text, p_gerekce text default null) returns jsonb
language plpgsql security definer set search_path to '' as $function$
declare h oyun.profiller := oyun.profil_bul(p_kad); p oyun.profiller; y text := btrim(coalesce(p_yeni, '')); t timestamptz := oyun.simdi();
begin
  if h.id is null then raise exception 'Oyuncu bulunamadı.'; end if;
  p := oyun_yonetim.mod_ad_yetkili(h.id);
  if y !~ '^[A-Za-z0-9_çğıöşüÇĞİÖŞÜ]{3,20}$' then raise exception 'Kullanıcı adı 3-20 karakter olmalı; harf, rakam ve alt çizgi kullanılabilir.'; end if;
  if y = h.kad then raise exception 'Yeni kullanıcı adı şimdikiyle aynı.'; end if;
  if oyun.yasakli_kad(y) or oyun.bolucu(y) or oyun.kufurlu(y) then raise exception 'Bu kullanıcı adı kullanılamaz.'; end if;
  if exists (select 1 from oyun.profiller x where lower(x.kad) = lower(y) and x.id <> h.id)
     or exists (select 1 from oyun_yonetim.kayit_basvurulari x where x.user_id <> h.id and lower(x.kad) = lower(y) and x.durum in ('beklemede', 'onaylandi')) then
    raise exception 'Bu kullanıcı adı kullanımda.';
  end if;
  update oyun.profiller set kad = y where id = h.id;
  insert into oyun.kad_gecmis (user_id, eski, yeni, zaman) values (h.id, h.kad, y, t);
  update oyun_yonetim.kayit_basvurulari b
     set kad = y, kad_bekliyor = false,
         ad_bekliyor = b.ad_bekliyor and exists (select 1 from oyun.profiller x where x.id = h.id and nullif(btrim(coalesce(x.ad_soyad, '')), '') is null),
         ad_bekliyor_neden = case when b.ad_bekliyor and exists (select 1 from oyun.profiller x where x.id = h.id and nullif(btrim(coalesce(x.ad_soyad, '')), '') is null) then b.ad_bekliyor_neden end
   where b.user_id = h.id;
  perform oyun.bildir(h.id, format('Oyun yönetimi kullanıcı adını %s olarak değiştirdi.%s', y, coalesce(' Gerekçe: ' || nullif(btrim(p_gerekce), ''), '')), t);
  perform oyun.mod_log(p, 'kad_degistir', h.kad, y || coalesce(' · ' || nullif(btrim(p_gerekce), ''), ''));
  return jsonb_build_object('tamam', true, 'kad', y, 'eski', h.kad);
end $function$;

revoke all on function public.mod_kayit_karar_hedef(uuid, boolean, text, text, boolean) from public, anon;
revoke all on function public.mod_ad_reddet(text, text, text) from public, anon;
revoke all on function public.mod_ad_soyad_degistir(text, text, text) from public, anon;
revoke all on function public.mod_kad_degistir(text, text, text) from public, anon;
grant execute on function public.mod_kayit_karar_hedef(uuid, boolean, text, text, boolean) to authenticated;
grant execute on function public.mod_ad_reddet(text, text, text) to authenticated;
grant execute on function public.mod_ad_soyad_degistir(text, text, text) to authenticated;
grant execute on function public.mod_kad_degistir(text, text, text) to authenticated;
revoke all on function oyun_yonetim.mod_ad_yetkili(uuid) from public, anon, authenticated;
revoke all on function oyun_yonetim.isim_benzer(text) from public, anon;
revoke all on function oyun_yonetim.ret_hedef(text, text) from public, anon;

-- Uzun fonksiyonlarda yalnız ilgili satırlar yamalanır (tanımın geri kalanı aynen kalır).
do $yama$
declare d text; y text;
begin
  -- Kayıt masası listesi: inceleme sonucu, kilit durumu ve "benziyor" uyarısı.
  if to_regprocedure('public.admin_kayit_basvurulari()') is null or to_regprocedure('oyun_yonetim.hizli_giris_engel(uuid,text,text)') is null then return; end if;
  d := pg_get_functiondef('public.admin_kayit_basvurulari()'::regprocedure);
  if position('''kad_bekliyor''' in d) = 0 then
    y := replace(d, '''ret_neden'',b.ret_neden,', '''ret_neden'',b.ret_neden,''inceleme'',b.inceleme,''ad_bekliyor'',b.ad_bekliyor,''kad_bekliyor'',b.kad_bekliyor,');
    y := replace(y, 'then oyun_yonetim.isim_uyari(b.ad_soyad) end,',
                    'then coalesce(oyun_yonetim.isim_uyari(b.ad_soyad), ''benziyor: '' || oyun_yonetim.isim_benzer(b.ad_soyad)) end,');
    y := replace(y, 'Reddedersen ad (ya da kullanıcı adı) sıfırlanır ve oyuncuya ücretsiz ad değiştirme hakkı verilir;',
                    'Reddederken neyi reddettiğini seç (ad soyad, kullanıcı adı ya da ikisi): seçtiğin sıfırlanır, oyuncuya uyarı gider ve düzeltene kadar oyunda işlem yapamaz;');
    if y = d or position('isim_benzer' in y) = 0 or position('''kad_bekliyor''' in y) = 0 or position('neyi reddettiğini' in y) = 0 then raise exception 'admin_kayit_basvurulari yaması tutmadı'; end if;
    execute y;
  end if;
  -- Otomatik ön onay: bilinen kişi adına benzeyen ad moderatör onayına düşer.
  d := pg_get_functiondef('oyun_yonetim.hizli_giris_engel(uuid,text,text)'::regprocedure);
  if position('isim_benzer' in d) = 0 then
    y := replace(d, '  if oyun.kufurlu(p_ad) or oyun.kufurlu(p_kad) then return ''uygunsuz kelime''; end if;',
                    '  if oyun_yonetim.isim_benzer(p_ad) is not null then return ''bilinen kişi adına benziyor''; end if;' || E'\n' ||
                    '  if oyun.kufurlu(p_ad) or oyun.kufurlu(p_kad) then return ''uygunsuz kelime''; end if;');
    if y = d then raise exception 'hizli_giris_engel yaması tutmadı'; end if;
    execute y;
  end if;
end $yama$;
