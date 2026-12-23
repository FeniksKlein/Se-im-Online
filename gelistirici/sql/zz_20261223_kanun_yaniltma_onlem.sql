-- 23.12.2026 · KANUN TEKLİFİNDE YANILTMA ÖNLEMİ (Ercan: "yanıltmalı teklif verenler olmasın diye bilerek veya bilmeyerek önlem al").
-- Olay: "Erken seçim." başlıklı kural kanunu (#2534) aslında servet vergisini ‰10 yapıyordu.
--  • Sonucu olan tekliflerde başlığı sistem yazar ("Servet vergisi: ‰0 → ‰10"); oyuncunun başlığı gerekçede kalır.
--  • Yazıda seçilen kural/vergi hiç geçmiyorsa teklif kabul edilmez; "erken seçim" başlığı gerçek önergeye yönlendirilir.
--  • Gerekçenin başına "Kabul edilirse uygulanacak tek değişiklik: …" ya da (serbest) "tavsiye niteliğindedir" notu eklenir.
create or replace function oyun.kanun_resmi_baslik(p_tur text, v jsonb)
returns text language plpgsql stable set search_path to '' as $f$
declare r text; x text; o text;
begin
  o := replace(trim_scale(coalesce(v->>'oran', v->>'deger', v->>'baraj')::numeric)::text, '.', ',');
  if p_tur = 'duzenleme' then
    select format('%s: %s → %s', d.ad, oyun.duz_yaz(d.kod, oyun.duz(d.kod)), oyun.duz_yaz(d.kod, (v->>'deger')::numeric))
      into r from oyun.duzenleme_tanim d where d.kod = v->>'kod';
  elsif p_tur = 'secim' then
    r := format('Seçim barajı: yeni oran %%%s', o);
  elsif p_tur = 'iptal' then
    select format('Kararname iptali: %s sayılı "%s"', k.no, left(k.baslik, 80)) into r from oyun.kararnameler k where k.id = (v->>'kararname_id')::bigint;
  elsif p_tur = 'anayasa' then
    x := oyun.anayasa_aciklama(v);
    r := 'Anayasa değişikliği: ' || split_part(split_part(x, '. ', 1), ';', 1);
  elsif v->>'ozel_tur' = 'sirket_vergisi' then
    r := case v->>'islem'
      when 'yeni' then format('Yeni vergi: %s %%%s', v->>'ad', o)
      when 'kaldir' then format('%s kaldırılsın', v->>'ad')
      else format('%s: %%%s → %%%s', v->>'ad', (select replace(trim_scale(e.oran::numeric)::text, '.', ',') from oyun.eko_vergi_turleri e where e.kod = v->>'kod'), o) end;
  elsif coalesce(v->>'ozel_tur', v->>'eylem') = 'vergi' then
    r := format('Gelir vergisi: yeni oran %%%s', o);
  elsif coalesce(v->>'ozel_tur', v->>'eylem') = 'borc_affi' then
    r := format('Kredi affı: %%%s', o);
  end if;
  return left(r, 160);
exception when others then return null;
end $f$;
revoke all on function oyun.kanun_resmi_baslik(text, jsonb) from public;

do $yama$
declare d text; capa text;
begin
  d := pg_get_functiondef('public.kanun_teklif(text,text,text,jsonb)'::regprocedure);
  if d not like '%RESMI_BASLIK%' then
    capa := '  select * into s from oyun.kanun_suresi();';
    if (length(d) - length(replace(d, capa, ''))) / length(capa) <> 1 then raise exception 'kanun_teklif: yama yeri bulunamadı'; end if;
    execute replace(d, capa, $x$  /*RESMI_BASLIK*/ -- Sonucu olan tekliflerde başlığı sistem yazar; oyuncunun başlığı gerekçede kalır.
  if p_tur = 'duzenleme' and oyun.tr_kucuk(b) ~ '(erken seçim|seçim\S* (yenilen|öne))' then
    raise exception 'Erken seçim kural kanunuyla istenemez. Devlet bölümündeki "Erken seçim" önergesini kullan. Bu ekranda seçtiğin kural: %', oyun.kanun_resmi_baslik(p_tur, v);
  end if;
  if p_tur in ('duzenleme','secim','iptal','anayasa') and oyun.kanun_resmi_baslik(p_tur, v) is not null then
    m := 'Teklif sahibinin başlığı: ' || b || E'\n\n' || m;
    b := oyun.kanun_resmi_baslik(p_tur, v);
  end if;
$x$ || capa);
  end if;

  d := pg_get_functiondef('public.eko_vergi_kanun_teklif(text,text,numeric,text,text,text,text)'::regprocedure);
  if d not like '%RESMI_BASLIK%' then
    capa := ' select * into s from oyun.kanun_suresi();';
    if (length(d) - length(replace(d, capa, ''))) / length(capa) <> 1 then raise exception 'eko_vergi_kanun_teklif: yama yeri bulunamadı'; end if;
    execute replace(d, capa, $x$ /*RESMI_BASLIK*/
 m := 'Teklif sahibinin başlığı: ' || b || E'\n\n' || m;
 b := coalesce(oyun.kanun_resmi_baslik('serbest', jsonb_build_object('ozel_tur','sirket_vergisi','kod',p_kod,'islem',p_islem,'oran',round(coalesce(p_oran,0),2),
   'ad',case when p_islem='yeni' then btrim(p_ad) else mevcut.ad end)), b);
$x$ || capa);
  end if;

  d := pg_get_functiondef('public.ekonomi_kanun_teklif(text,text,text,numeric)'::regprocedure);
  if d not like '%RESMI_BASLIK%' then
    capa := '  select * into s from oyun.kanun_suresi();';
    if (length(d) - length(replace(d, capa, ''))) / length(capa) <> 1 then raise exception 'ekonomi_kanun_teklif: yama yeri bulunamadı'; end if;
    execute replace(d, capa, $x$  /*RESMI_BASLIK*/
  m := 'Teklif sahibinin başlığı: ' || b || E'\n\n' || m;
  b := coalesce(oyun.kanun_resmi_baslik('serbest', v), b);
$x$ || capa);
  end if;

  select pg_get_functiondef(oid) into strict d from pg_proc where proname = 'ozel_kanun_teklif' and pronamespace = 'oyun'::regnamespace;
  if d not like '%RESMI_BASLIK%' then
    capa := '  select * into s from oyun.kanun_suresi();';
    if (length(d) - length(replace(d, capa, ''))) / length(capa) <> 1 then raise exception 'ozel_kanun_teklif: yama yeri bulunamadı'; end if;
    execute replace(d, capa, $x$  /*RESMI_BASLIK*/
  m := 'Teklif sahibinin başlığı: ' || b || E'\n\n' || m;
  b := coalesce(oyun.kanun_resmi_baslik('serbest', veri), b);
$x$ || capa);
  end if;
end $yama$;

-- Seçilen kural/vergi ile yazının konusu uyuşuyor mu? Uyuşmuyorsa kuralın adını, uyuşuyorsa null döner.
create or replace function oyun.kanun_konu_uyusmaz(p_tur text, v jsonb, p_yazi text)
returns text language plpgsql stable set search_path to '' as $f$
declare h text := translate(oyun.tr_kucuk(coalesce(p_yazi, '')), 'çğıöşüâîû', 'cgiosuaiu'); kod text := v->>'kod'; ad text; r text;
begin
  if p_tur = 'duzenleme' or (p_tur = 'anayasa' and v->>'madde' in ('duzenleme', 'serbest_birak')) then
    select d.ad into ad from oyun.duzenleme_tanim d where d.kod = v->>'kod';
    r := case kod
      when 'servet_vergisi' then 'servet'
      when 'oy_cezasi' then 'sandig|sandik|ceza'
      when 'yeni_hibe' then 'hibe|hos ?geldin|yeni (gelen|vatandas|oyuncu)'
      when 'aday_destek' then 'aday|katilim fon'
      when 'seri_tavan' then 'devamlilik|prim'
      when 'vekil_kesinti' then 'devamsiz|kesinti|katilmayan|yoklama'
      when 'kumbara_saat' then 'kumbara|maas'
      when 'hosgeldin' then 'hemsehri|hos ?geldin'
      when 'emlak' then 'emlak|mulk|konut|gayrimenkul'
      when 'mulk_vergi_ulusal' then 'emlak|mulk|konut|gayrimenkul'
      when 'mulk_vergi_yerel' then 'emlak|mulk|konut|gayrimenkul' end;
  elsif v->>'ozel_tur' = 'sirket_vergisi' and v->>'islem' <> 'yeni' then
    ad := v->>'ad';
    r := case kod
      when 'gelir' then 'gelir'
      when 'damga' then 'damga'
      when 'kdv' then 'kdv|katma deger'
      when 'stopaj' then 'stopaj|kar pay|temettu'
      when 'kurumlar' then 'kurumlar|sirket' end;
  elsif coalesce(v->>'ozel_tur', v->>'eylem') = 'vergi' then ad := 'Gelir vergisi'; r := 'gelir|vergi';
  elsif coalesce(v->>'ozel_tur', v->>'eylem') = 'borc_affi' then ad := 'Kredi affı'; r := 'borc|kredi|faiz';
  elsif p_tur = 'secim' then ad := 'Seçim barajı'; r := 'baraj';
  end if;
  if r is null or ad is null or h ~ r then return null; end if;
  return ad;
end $f$;
revoke all on function oyun.kanun_konu_uyusmaz(text, jsonb, text) from public;

create or replace function oyun.kanun_onlem_tg()
returns trigger language plpgsql set search_path to '' as $f$
declare v jsonb := coalesce(new.veri, '{}'::jsonb); ad text; ayni boolean := false; sonuclu boolean;
begin
  if new.teklif_eden is null or v ? 'dunya_anlasma' then return new; end if;
  -- Serbest teklif: erken seçim başlığı kullanılamaz; sonucu olmadığı en üstte yazar.
  if oyun.kanun_sembolik_mi(new) then
    if translate(oyun.tr_kucuk(new.baslik), 'çı', 'ci') ~ 'erken secim' then
      raise exception 'Erken seçim kanun teklifiyle istenemez; kabul edilse bile seçim yapılmaz. Devlet bölümündeki erken seçim önergesini kullan.';
    end if;
    new.metin := 'Not: Bu teklif tavsiye niteliğindedir. Kabul edilse de oyun kurallarını değiştirmez.' || E'\n\n' || new.metin;
    return new;
  end if;
  sonuclu := new.tur in ('duzenleme', 'secim', 'iptal', 'anayasa') or v->>'ozel_tur' in ('sirket_vergisi', 'vergi', 'borc_affi') or v->>'eylem' in ('vergi', 'borc_affi');
  if not sonuclu then return new; end if;
  ad := oyun.kanun_konu_uyusmaz(new.tur, v, new.metin);
  if ad is not null then
    raise exception 'Yazdığın konu ile seçtiğin kural uyuşmuyor. Seçtiğin kural: "%". Yanlış seçtiysen listeden doğru kuralı seç. Doğruysa başlıkta ya da gerekçede "%" yaz.', ad, ad;
  end if;
  if new.tur = 'duzenleme' then
    select oyun.duz(v->>'kod') = (v->>'deger')::numeric
           and not exists (select 1 from oyun.duzenlemeler d where d.kod = v->>'kod' and d.kaynak = 'kararname') into ayni;
  elsif v->>'ozel_tur' = 'sirket_vergisi' and v->>'islem' = 'oran' then
    select exists (select 1 from oyun.eko_vergi_turleri e where e.kod = v->>'kod' and e.aktif and e.oran = (v->>'oran')::numeric) into ayni;
  end if;
  if ayni then raise exception 'Değer şu ankiyle aynı; teklif hiçbir şeyi değiştirmez. Yeni değeri yazıp tekrar gönder.'; end if;
  new.metin := 'Kabul edilirse uygulanacak tek değişiklik: ' || new.baslik || E'\n\n' || new.metin;
  return new;
end $f$;
revoke all on function oyun.kanun_onlem_tg() from public;
drop trigger if exists kanun_onlem on oyun.kanunlar;
create trigger kanun_onlem before insert on oyun.kanunlar for each row execute function oyun.kanun_onlem_tg();
