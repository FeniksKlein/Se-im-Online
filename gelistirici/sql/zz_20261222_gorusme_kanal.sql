-- =====================================================================
-- 22.12.2026 · RANDEVU VE ZİYARET — sohbet kanalı bağlantısı ve makam ajandası
-- Görüşme odası "gr:<id>" sohbet kanalıdır. Aşağıdaki fonksiyonlar canlıdaki tanımlarından YERİNDE yamalandı
-- (yalnız /* GORUSME... */ işaretli satırlar eklendi); geri kalanı birebir aynıdır.
--   kanal_coz, kanal_yazabilir, kanal_baslik, kanal_etiket, kanal_hata, kanal_yaz_hata : oda okuma/yazma kapısı
--   mod_kanal_ad, mod_kanal_grup, mod_sohbet_dizin : "Tüm grup sohbetlerini görme" yetkili moderatörler odaları görür
--   rp_gorunur, resmi_program_yap : makam ajandasındaki tek tıkla "Esnaf, oda ve STK ziyareti" (mv_esnaf) kalktı;
--                                   yerini planlı ziyaret aldı (Ercan: "havada kalıyor, planlı olsun")
-- zz_20261222_gorusme.sql'den SONRA çalışır.
-- =====================================================================

CREATE OR REPLACE FUNCTION oyun.kanal_coz(p oyun.profiller, p_kanal text)
 RETURNS text
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
declare gid bigint;
begin
  /* GORUSME_ODASI */ if p_kanal like 'gr:%' then
    if p_kanal !~ '^gr:[0-9]{1,18}$' then return null; end if;
    gid := substr(p_kanal, 4)::bigint;
    if oyun.gr_oda_okur(gid, p.id) then return 'gr:' || gid; end if;
    return null;
  end if;
  if p_kanal like 'og:%' then
    if p_kanal !~ '^og:[0-9]{1,18}$' then return null; end if;
    gid := substr(p_kanal, 4)::bigint;
    if oyun.sgrup_uye_mi(gid, p.id) then return 'og:' || gid; end if;
    return null;
  end if;
  if p_kanal = 'yardim' then
    if oyun.yardim_acik() or oyun.yardim_gorevli_mi(p) then return 'yardim'; end if;
    return null;
  end if;
  return case p_kanal
    when 'genel' then 'genel'
    when 'il' then 'il:' || p.il_id
    when 'vilayet' then case when oyun.vali_il(p.id) is not null and oyun.vali_il(p.id) is distinct from p.il_id then 'il:' || oyun.vali_il(p.id) end
    when 'belediye' then 'belediye:' || p.il_id
    when 'parti' then case when p.parti_id is null then null else 'parti:' || p.parti_id end
    when 'duyuru' then case when p.parti_id is null or exists (select 1 from oyun.partiler pk where pk.id = p.parti_id and pk.kapali) then null else 'duyuru:' || p.parti_id end
    when 'meclis' then 'meclis'
    when 'ittifak' then (
      select 'ittifak:' || u.ittifak_id
      from oyun.ittifak_uyeler u
      join oyun.partiler pa on pa.id = u.parti_id
      where u.parti_id = p.parti_id
        and not pa.kapali
        and (
          pa.gb = p.id
          or exists (select 1 from oyun.parti_gby g where g.parti_id = pa.id and g.user_id = p.id)
          or exists (select 1 from oyun.parti_teskilat_gorev tg where tg.parti_id = pa.id and tg.user_id = p.id and tg.aktif)
          or exists (select 1 from oyun.makamlar m where m.user_id = p.id and m.tur = 'mv' and m.bit is null)
        )
    )
    when 'kabine' then case when exists (
      select 1 from oyun.makamlar where user_id = p.id and bit is null and tur in ('cb','bakan','cb_yardimcisi')
    ) then 'kabine' end
    when 'grup' then case
      when oyun.aktif_mv_parti(p.id) is not null then 'grup:' || oyun.aktif_mv_parti(p.id)
      when exists (select 1 from oyun.partiler pa where pa.gb = p.id and pa.id = p.parti_id) then 'grup:' || p.parti_id end
    when 'divan' then case when exists (
      select 1 from oyun.makamlar where user_id = p.id and bit is null and tur in ('tbmm','bskv','grup_bskv')
    ) then 'divan' end
    when 'yonetim' then (
      select 'yonetim:' || pa.id from oyun.partiler pa
      where pa.id = p.parti_id and not pa.kapali
        and (pa.gb = p.id or exists (select 1 from oyun.parti_gby g where g.parti_id = pa.id and g.user_id = p.id))
    )
    else null end;
end $function$;

CREATE OR REPLACE FUNCTION oyun.kanal_yazabilir(p oyun.profiller, kod text)
 RETURNS boolean
 LANGUAGE sql
 STABLE
 SET search_path TO 'oyun', 'public', 'extensions', 'pg_temp'
AS $function$
  select case when kod ~ '^gr:[0-9]{1,18}$' then oyun.gr_oda_yazar(substr(kod, 4)::bigint, p.id) /* GORUSME_ODASI */ else case kod
    when 'meclis' then oyun.meclis_yazabilir(p.id)
    when 'belediye' then exists (select 1 from oyun.makamlar m where m.user_id = p.id and m.bit is null and m.tur in ('bel','mv') and m.il_id = p.il_id)
    when 'yardim' then oyun.yardim_acik()
    when 'duyuru' then oyun.parti_duyuru_yetkili(p.id, p.parti_id)
    else true end end
$function$;

CREATE OR REPLACE FUNCTION oyun.kanal_baslik(p oyun.profiller, kod text)
 RETURNS text
 LANGUAGE sql
 STABLE
 SET search_path TO 'oyun', 'public', 'extensions', 'pg_temp'
AS $function$
  select case when kod ~ '^og:[0-9]{1,18}$' then (select g.ad from oyun.sohbet_grup g where g.id = substr(kod, 4)::bigint)
  when kod ~ '^gr:[0-9]{1,18}$' then oyun.gr_baslik(substr(kod, 4)::bigint) /* GORUSME_ODASI */
  else case kod
    when 'genel' then 'Türkiye Meydanı' when 'yardim' then 'Yardım Masası'
    when 'il' then (select ad from oyun.iller where id = p.il_id) || ' Kahvesi'
    when 'vilayet' then (select ad from oyun.iller where id = oyun.vali_il(p.id)) || ' Kahvesi · Valilik'
    when 'belediye' then (select ad from oyun.iller where id = p.il_id) || ' Belediye Meclisi'
    when 'parti' then (select ad from oyun.partiler where id = p.parti_id)
    when 'yonetim' then (select kisa from oyun.partiler where id = p.parti_id) || ' Yönetim Kurulu'
    when 'duyuru' then (select kisa from oyun.partiler where id = p.parti_id) || ' Parti Duyuruları'
    when 'meclis' then 'TBMM Genel Kurulu'
    when 'kabine' then 'Bakanlar Kurulu'
    when 'grup' then (select kisa from oyun.partiler where id = coalesce(oyun.aktif_mv_parti(p.id), p.parti_id)) || ' Meclis Grubu'
    when 'divan' then 'TBMM Başkanlık Divanı ve Danışma Kurulu'
    when 'ittifak' then (select i.ad from oyun.ittifak_uyeler u join oyun.ittifaklar i on i.id = u.ittifak_id where u.parti_id = p.parti_id)
  end end
$function$;

CREATE OR REPLACE FUNCTION oyun.kanal_etiket(k text)
 RETURNS text
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare on_ text := split_part(coalesce(k,''), ':', 1); n bigint; ad text;
begin
  begin n := nullif(split_part(k, ':', 2), '')::bigint; exception when others then n := null; end;
  begin
    case on_
      when 'genel' then return 'Türkiye sohbeti';
      when 'meclis' then return 'TBMM Genel Kurulu';
      when 'parti' then select kisa into ad from oyun.partiler where id = n; return coalesce(ad, 'Parti') || ' parti sohbeti';
      when 'yonetim' then select kisa into ad from oyun.partiler where id = n; return coalesce(ad, 'Parti') || ' yönetim sohbeti';
      when 'duyuru' then select kisa into ad from oyun.partiler where id = n; return coalesce(ad, 'Parti') || ' duyuru kanalı';
      when 'grup' then select kisa into ad from oyun.partiler where id = n; return coalesce(ad, 'Parti') || ' Meclis grubu sohbeti';
      when 'il' then select i.ad into ad from oyun.iller i where i.id = n; return coalesce(ad, 'İl') || ' il sohbeti';
      when 'belediye' then select i.ad into ad from oyun.iller i where i.id = n; return coalesce(ad, 'İl') || ' belediye sohbeti';
      when 'ittifak' then select to_jsonb(x)->>'ad' into ad from oyun.ittifaklar x where x.id = n; return coalesce(ad, 'İttifak') || ' ittifak sohbeti';
      when 'gr' then return 'Görüşme odası: ' || coalesce(oyun.gr_baslik(n), '#' || n); /* GORUSME_ODASI */
      when 'og' then select to_jsonb(x)->>'ad' into ad from oyun.sohbet_grup x where x.id = n; return 'Özel grup: ' || coalesce(ad, '#' || n);
      else return coalesce(nullif(k, ''), 'bilinmeyen kanal');
    end case;
  exception when others then return k;
  end;
end $function$;

CREATE OR REPLACE FUNCTION oyun.kanal_hata(kod text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  select case when kod like 'og:%' then 'Bu sohbet grubunun üyesi değilsin ya da grup kapatıldı.'
  when kod like 'gr:%' then 'Bu görüşme odasına yalnız görüşmenin katılımcıları girebilir; oda görüşme saatinde açılır.' /* GORUSME_ODASI */
  else case kod
    when 'yardim' then 'Yardım Masası kapatıldı. Soru, şikâyet ve destek talepleri için Ben › Yönetime Yaz bölümünü kullanabilirsin.'
    when 'ittifak' then 'İttifak sohbetine yalnızca üye partilerin genel başkanları, yönetimi, il başkanları ve milletvekilleri girebilir.'
    when 'kabine' then 'Bakanlar Kurulu sohbetine yalnızca cumhurbaşkanı ve bakanlar girebilir.'
    when 'yonetim' then 'Parti yönetimi sohbetine yalnızca genel başkan ve genel başkan yardımcıları girebilir.'
    when 'grup' then 'Meclis grubu sohbetine yalnızca partinin milletvekilleri ve genel başkanı girebilir.'
    when 'divan' then 'Başkanlık Divanı sohbetine TBMM Başkanı, başkanvekilleri ve grup başkanvekilleri girebilir.'
    else 'Parti sohbeti için bir partiye üye olmalısın.' end end
$function$;

CREATE OR REPLACE FUNCTION oyun.kanal_yaz_hata(kod text)
 RETURNS text
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO 'oyun', 'public', 'extensions', 'pg_temp'
AS $function$
  select case when kod like 'gr:%' then 'Görüşme odası şu an yazmaya kapalı. Oda yalnız görüşme saatinde açıktır.' /* GORUSME_ODASI */ else case kod
    when 'belediye' then 'Belediye meclisinde yalnızca o ilin belediye başkanı ve milletvekilleri söz alabilir; herkes izleyebilir.'
    when 'yardim' then 'Yardım Masası kapatıldı. Soru, şikâyet ve destek talepleri için Ben › Yönetime Yaz bölümünü kullanabilirsin.'
    when 'duyuru' then 'Parti duyurularını yalnızca genel başkan, genel başkan yardımcıları ve parti sözcüsü yazabilir. Sen okuyabilirsin.'
    else 'Genel Kurul''da yalnızca milletvekilleri, bakanlar ve cumhurbaşkanı söz alabilir.' end end
$function$;

CREATE OR REPLACE FUNCTION oyun.mod_kanal_ad(k text)
 RETURNS text
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  select case split_part(k, ':', 1)
    when 'genel' then 'Genel' when 'yardim' then 'Yardım Masası' when 'meclis' then 'Meclis' when 'kabine' then 'Kabine' when 'divan' then 'TBMM Başkanlık Divanı'
    when 'il' then coalesce((select i.ad from oyun.iller i where i.id::text = split_part(k, ':', 2)), 'İl') || ' sohbeti'
    when 'belediye' then coalesce((select i.ad from oyun.iller i where i.id::text = split_part(k, ':', 2)), 'İl') || ' belediyesi'
    when 'parti' then coalesce((select p.kisa from oyun.partiler p where p.id::text = split_part(k, ':', 2)), 'Parti') || ' parti sohbeti'
    when 'duyuru' then coalesce((select p.kisa from oyun.partiler p where p.id::text = split_part(k, ':', 2)), 'Parti') || ' parti duyuruları'
    when 'yonetim' then coalesce((select p.kisa from oyun.partiler p where p.id::text = split_part(k, ':', 2)), 'Parti') || ' yönetimi'
    when 'grup' then coalesce((select p.kisa from oyun.partiler p where p.id::text = split_part(k, ':', 2)), 'Parti') || ' Meclis grubu'
    when 'ittifak' then coalesce((select a.ad from oyun.ittifaklar a where a.id::text = split_part(k, ':', 2)), 'İttifak')
    when 'gr' then 'Görüşme: ' || coalesce((select oyun.gr_baslik(g.id) from oyun.gorusme g where g.id::text = split_part(k, ':', 2)), '#' || split_part(k, ':', 2)) /* GORUSME_ODASI */
    when 'og' then 'Grup: ' || coalesce((select g.ad from oyun.sohbet_grup g where g.id::text = split_part(k, ':', 2)), '#' || split_part(k, ':', 2))
    else k end
$function$;

CREATE OR REPLACE FUNCTION oyun.mod_kanal_grup(k text)
 RETURNS boolean
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  select split_part(k, ':', 1) in ('parti','duyuru','yonetim','ittifak','kabine','belediye','og','grup','divan','gr')
$function$;

CREATE OR REPLACE FUNCTION public.mod_sohbet_dizin()
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'oyun', 'public', 'pg_temp'
AS $function$
declare p oyun.profiller := oyun.yetki_zorunlu('sikayet'); t timestamptz := oyun.simdi(); tum boolean := oyun.yetkili(p.id, 'sohbet_tum');
        alt bigint; s jsonb; bos jsonb := jsonb_build_object('n', 0, 'i', 0);
begin
  select coalesce(max(id), 0) - 150000 into alt from oyun.mesajlar;
  select coalesce(jsonb_object_agg(z.kanal, jsonb_build_object('n', z.n, 'i', z.i, 's', z.s)), '{}'::jsonb) into s from (
    select kanal, count(*) filter (where zaman > t - interval '24 hours') n,
           count(*) filter (where zaman > t - interval '24 hours' and not gizli and cardinality(coalesce(mod_isaret, '{}'::text[])) > 0) i, max(zaman) s
      from oyun.mesajlar where id > alt and zaman > t - interval '7 days'
       and (oyun.mod_kanal_acik(kanal) or (tum and oyun.mod_kanal_grup(kanal))) group by kanal) z;
  return jsonb_build_object('zaman', t, 'tum_yetki', tum, 'resmi_yetki', oyun.sohbet_resmi_yetkili(p),
    'genel', (select jsonb_agg(jsonb_build_object('kanal', x.k, 'ad', x.ad) || coalesce(s->x.k, bos) order by x.sira)
                from (values ('genel', 'Genel sohbet', 1), ('meclis', 'Meclis', 2), ('yardim', 'Yardım Masası', 3)) x(k, ad, sira)
               where x.k <> 'yardim' or s ? 'yardim'),
    'iller', (select jsonb_agg(jsonb_build_object('kanal', 'il:' || i.id, 'ad', i.ad, 'id', i.id) || coalesce(s->('il:' || i.id), bos) order by i.ad) from oyun.iller i),
    'partiler', case when tum then (select coalesce(jsonb_agg(jsonb_build_object('id', pa.id, 'ad', pa.ad, 'kisa', pa.kisa, 'renk', pa.renk,
                    'uye', (select count(*) from oyun.profiller pr where pr.parti_id = pa.id and not coalesce(pr.yasakli, false)),
                    'kanallar', jsonb_build_array(
                      jsonb_build_object('kanal', 'parti:' || pa.id, 'ad', 'Parti sohbeti') || coalesce(s->('parti:' || pa.id), bos),
                      jsonb_build_object('kanal', 'yonetim:' || pa.id, 'ad', 'Parti yönetimi') || coalesce(s->('yonetim:' || pa.id), bos),
                      jsonb_build_object('kanal', 'grup:' || pa.id, 'ad', 'Meclis grubu') || coalesce(s->('grup:' || pa.id), bos),
                      jsonb_build_object('kanal', 'duyuru:' || pa.id, 'ad', 'Parti duyuruları') || coalesce(s->('duyuru:' || pa.id), bos)))
                    order by coalesce((s->('parti:' || pa.id)->>'n')::int, 0) desc, pa.ad), '[]'::jsonb)
                  from oyun.partiler pa where not coalesce(pa.kapali, false)) end,
    'ittifaklar', case when tum then (select coalesce(jsonb_agg(jsonb_build_object('kanal', 'ittifak:' || a.id, 'ad', a.ad) || coalesce(s->('ittifak:' || a.id), bos) order by a.ad), '[]'::jsonb)
                  from oyun.ittifaklar a) end,
    'gruplar', case when tum then (select coalesce(jsonb_agg(g.j order by g.son desc nulls last, g.ad), '[]'::jsonb) from (
                    select jsonb_build_object('kanal', 'og:' || sg.id, 'ad', sg.ad, 'kurucu', oyun.kad(sg.kurucu), 'acik', coalesce(sg.herkese_acik, false),
                             'uye', (select count(*) from oyun.sohbet_grup_uye u where u.grup_id = sg.id and u.aktif)) || coalesce(s->('og:' || sg.id), bos) j,
                           (s->('og:' || sg.id)->>'s')::timestamptz son, sg.ad
                      from oyun.sohbet_grup sg where not coalesce(sg.kapali, false)
                     order by (s->('og:' || sg.id)->>'s')::timestamptz desc nulls last, sg.id desc limit 200) g) end,
    'kurumlar', case when tum then (select coalesce(jsonb_agg(x.j order by x.sira, x.ad), '[]'::jsonb) from (
                    select jsonb_build_object('kanal', 'kabine', 'ad', 'Kabine') || coalesce(s->'kabine', bos) j, 1 sira, 'Kabine'::text ad
                    union all select jsonb_build_object('kanal', 'divan', 'ad', 'TBMM Başkanlık Divanı') || coalesce(s->'divan', bos), 2, 'Divan'
                    union all select jsonb_build_object('kanal', 'belediye:' || i.id, 'ad', i.ad || ' Belediyesi') || (s->('belediye:' || i.id)), 3, i.ad
                                from oyun.iller i where s ? ('belediye:' || i.id)
                    /* GORUSME_ODASI */ union all select jsonb_build_object('kanal', 'gr:' || gg.id, 'ad', oyun.gr_baslik(gg.id)) || (s->('gr:' || gg.id)), 4, gg.id::text
                                from oyun.gorusme gg where gg.bas > t - interval '8 days' and s ? ('gr:' || gg.id)) x) end);
end $function$;

CREATE OR REPLACE FUNCTION oyun.rp_gorunur(p_kod text, p_makam text, p_bakanlik text, p_il smallint)
 RETURNS boolean
 LANGUAGE sql
 STABLE
 SET search_path TO ''
AS $function$
  select case
    when p_kod = 'mv_esnaf' then false /* GORUSME: esnaf ziyareti artık planlı (Randevu ve Ziyaret) */
    when p_kod in ('vl_yrd_yetki_ver', 'vl_yrd_yetki_geri') then
      exists (select 1 from oyun.makam_yardimci y where y.bitis is null and y.tur = 'vali' and y.il_id = p_il
                and y.amir = oyun.makam_yrd_amir(y.tur, y.bakanlik, y.il_id)
                and (y.yetki_devri is not null) = (p_kod = 'vl_yrd_yetki_geri'))
    when p_kod in ('bk_yrd_yetki_ver', 'bk_yrd_yetki_geri') then
      exists (select 1 from oyun.makam_yardimci y where y.bitis is null and y.tur = 'bakan' and y.bakanlik = p_bakanlik
                and y.amir = oyun.makam_yrd_amir(y.tur, y.bakanlik, y.il_id)
                and (y.yetki_devri is not null) = (p_kod = 'bk_yrd_yetki_geri'))
    when p_kod !~ '_yrd_(ata|al)$' then true
    else exists (select 1 from oyun.makam_yardimci y where y.bitis is null and y.tur = p_makam
                  and y.bakanlik is not distinct from case when p_makam = 'bakan' then p_bakanlik end
                  and y.il_id is not distinct from case when p_makam <> 'bakan' then p_il end
                  and y.amir = oyun.makam_yrd_amir(y.tur, y.bakanlik, y.il_id)) = (p_kod ~ '_al$') end
$function$;

CREATE OR REPLACE FUNCTION public.resmi_program_yap(p_kod text, p_il integer DEFAULT NULL::integer, p_hedef text DEFAULT NULL::text, p_metin text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); k oyun.resmi_program_tur; r record;
        il smallint; ilad text; h oyun.profiller; son timestamptz; mal numeric; v_kasa numeric; mt text; pid bigint; n int;
        bas text; ozet text;
begin
  select * into k from oyun.resmi_program_tur where kod = p_kod;
  if k.kod is null then raise exception 'Program bulunamadı.'; end if;
  /* GORUSME */ if k.kod = 'mv_esnaf' then
    raise exception 'Esnaf, oda ve STK ziyareti artık planlı yapılıyor: Menü › Randevu ve Ziyaret ekranından gün ve saat belirle; o saatte ilin esnafıyla görüşme odası açılır. (Ekranı göremiyorsan uygulamayı kapatıp yeniden aç.)';
  end if;
  select * into r from oyun.rp_makamlar(p.id) x where x.makam = k.makam limit 1;
  if r.makam is null then raise exception 'Bu programı yalnızca ilgili makam sahibi düzenleyebilir.'; end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('resmi_program'), pg_catalog.hashtext(p.id::text || k.kod));
  select max(zaman) into son from oyun.resmi_program where user_id = p.id and kod = k.kod;
  if son is not null and son + make_interval(hours => k.bekleme_saat) > t then
    raise exception 'Bu program % tarihinden sonra yeniden düzenlenebilir.', to_char((son + make_interval(hours => k.bekleme_saat)) at time zone 'Europe/Istanbul', 'DD.MM HH24:MI');
  end if;
  if k.kod in ('bk_yrd_yetki_ver', 'bk_yrd_yetki_geri') then /*BK_YRD_YETKI*/
    if p_metin is null or not (k.secenekler ? p_metin) then raise exception 'Listeden bir seçim yapmalısın.'; end if;
    perform oyun.bakan_yrd_yetki_ayarla(p.id, r.bakanlik, k.kod = 'bk_yrd_yetki_ver', r.unvan, t);
    return public.resmi_program_panel();
  end if;
  if k.kod in ('vl_yrd_yetki_ver', 'vl_yrd_yetki_geri') then /*VL_YRD_YETKI*/
    if p_metin is null or not (k.secenekler ? p_metin) then raise exception 'Listeden bir seçim yapmalısın.'; end if;
    perform oyun.vali_yrd_yetki_ayarla(p.id, r.il_id, k.kod = 'vl_yrd_yetki_ver', r.unvan, t);
    return public.resmi_program_panel();
  end if;
  if k.kod ~ '^(bk|bl|vl)_yrd_(ata|al)$|^(by|ly|vy)_istifa$' then /*RP_OZEL*/
    perform oyun.rp_ozel(k.kod, p.id, r.makam, r.bakanlik, r.il_id, r.unvan, p_hedef, p_metin, t);
    return public.resmi_program_panel();
  end if;
  if k.kod = 'au_oy' then perform oyun.asgari_oy(p.id, p_metin, t); return public.resmi_program_panel(); end if;
  if k.il_mod = 'sec' then
    select id, ad into il, ilad from oyun.iller where id = p_il;
    if il is null then raise exception 'Bir il seçmelisin.'; end if;
  elsif k.il_mod = 'kendi' then
    il := r.il_id; select ad into ilad from oyun.iller where id = il;
  end if;
  if k.hedef then
    if coalesce(btrim(p_hedef), '') = '' then raise exception 'Bir oyuncu seçmelisin.'; end if;
    h := oyun.profil_bul(p_hedef);
    if h.id is null or h.yasakli then raise exception 'Oyuncu bulunamadı.'; end if;
    if h.id = p.id then raise exception 'Kendine bu programı düzenleyemezsin.'; end if;
    if k.nisan is not null and exists(select 1 from oyun.devlet_nisan where user_id = h.id and ad = k.nisan and zaman > t - interval '30 days') then
      raise exception '% bu oyuncuya son 30 gün içinde zaten verildi.', k.nisan;
    end if;
    if k.nisan is null and exists(select 1 from oyun.resmi_program where kod = k.kod and hedef = h.id and zaman > t - interval '3 days') then
      raise exception 'Bu oyuncu son 3 gün içinde zaten kabul edildi.';
    end if;
  end if;
  if k.secenekler is not null then
    if p_metin is null or not (k.secenekler ? p_metin) then raise exception 'Listeden bir seçim yapmalısın.'; end if;
    mt := p_metin;
  elsif coalesce(btrim(p_metin), '') <> '' then
    mt := regexp_replace(oyun.metin_temizle(p_metin, 1000), '\s+', ' ', 'g');
  end if;
  if k.nisan is not null and coalesce(char_length(mt), 0) < 5 then raise exception 'Gerekçe en az 5 karakter olmalı.'; end if;

  IF k.kategori = 'Kabul' AND k.hedef AND k.nisan IS NULL THEN
    UPDATE oyun.resmi_kabul_davetleri
      SET durum = 'suresi_doldu', cevap_zaman = t
      WHERE davet_eden = p.id AND hedef = h.id AND kod = k.kod
        AND durum = 'bekliyor' AND son_tarih <= t;
    IF EXISTS (SELECT 1 FROM oyun.resmi_kabul_davetleri
       WHERE davet_eden = p.id AND hedef = h.id AND kod = k.kod
         AND durum = 'bekliyor' AND son_tarih > t) THEN
      RAISE EXCEPTION 'Bu oyuncuya gönderilmiş yanıt bekleyen davetin var.';
    END IF;
    INSERT INTO oyun.resmi_kabul_davetleri
      (kod,davet_eden,hedef,makam,unvan,bakanlik,il_id,metin,zaman,son_tarih)
    VALUES (k.kod,p.id,h.id,k.makam,r.unvan,r.bakanlik,il,mt,t,t + interval '72 hours');
    PERFORM oyun.bildir(h.id,
      format('Makam kabul daveti: %s %s seni makamında ağırlamak istiyor.%s Bildirimler ekranından kabul et veya reddet.',
      r.unvan,p.kad,coalesce(' Konu: ' || mt || '.', '')),t);
    RETURN public.resmi_program_panel();
  END IF;

  mal := oyun.rp_maliyet(k, coalesce(il, r.il_id));
  if k.kaynak = 'hazine' and mal > 0 then
    select hazine into v_kasa from oyun.ulke where id = 1 for update;
    if v_kasa < mal then raise exception 'Hazinede yeterli kaynak yok (% milyar ₺ gerekli).', mal; end if;
    update oyun.ulke set hazine = hazine - mal where id = 1;
  elsif k.kaynak = 'bakanlik' and mal > 0 then
    select k2.kasa into v_kasa from oyun.bakanlik_kasa k2 where k2.kod = r.bakanlik for update;
    if coalesce(v_kasa, 0) < mal then raise exception 'Bakanlık kasasında yeterli ödenek yok (% milyar ₺ gerekli).', mal; end if;
    perform oyun.bm_neden('program', k.ad || coalesce(' (' || ilad || ')', '')); /* BK_DEFTER */
    update oyun.bakanlik_kasa set kasa = kasa - mal where kod = r.bakanlik;
    perform oyun.bm_neden(null, null);
  elsif k.kaynak = 'belediye' and mal > 0 then
    select d.kasa into v_kasa from oyun.il_durum d where d.il_id = r.il_id for update;
    if coalesce(v_kasa, 0) < mal then raise exception 'Belediye kasasında yeterli para yok (% milyar ₺ gerekli).', mal; end if;
    update oyun.il_durum set kasa = kasa - mal where il_id = r.il_id;
  end if;
  if k.etki <> '{}'::jsonb then perform oyun.etki_uygula(k.etki, il); end if;
  if il is not null and k.il_etki <> '{}'::jsonb then
    update oyun.il_durum set
      gelisim = oyun.sinir(gelisim + coalesce((k.il_etki->>'gelisim')::numeric, 0), 0, 100),
      memnuniyet = oyun.sinir(memnuniyet + coalesce((k.il_etki->>'memnuniyet')::numeric, 0), 0, 100)
    where il_id = il;
  end if;
  insert into oyun.resmi_program(kod, user_id, makam, unvan, bakanlik, il_id, hedef, metin, zaman, katilim_bit)
  values (k.kod, p.id, k.makam, r.unvan, r.bakanlik, il, h.id, mt, t,
          case when k.katilim_saat > 0 then t + make_interval(hours => k.katilim_saat) end)
  returning id into pid;
  if k.kidem_yapan > 0 then perform oyun.kidem_ekle(p.id, k.kidem_yapan); end if;
  bas := r.unvan || ' ' || p.kad;
  if h.id is not null then
    if k.kidem_hedef > 0 then perform oyun.kidem_ekle(h.id, k.kidem_hedef); end if;
    if k.nisan is not null then
      insert into oyun.devlet_nisan(user_id, veren, program_id, ad, veren_unvan, gerekce, zaman) values (h.id, p.id, pid, k.nisan, r.unvan, mt, t);
      perform oyun.bildir(h.id, format('%s sana "%s" verdi. Gerekçe: %s Oyuncu kartında görünecek; kıdemin +%s.', bas, k.nisan, mt, k.kidem_hedef), t);
      ozet := format('%s, %s adlı oyuncuya %s verdi.', bas, h.kad, k.nisan);
    else
      perform oyun.bildir(h.id, format('%s seni makamında kabul etti.%s Kıdemin +%s.', bas, coalesce(' Görüşme: ' || mt || '.', ''), k.kidem_hedef), t);
      ozet := format('%s, %s adlı oyuncuyu makamında kabul etti%s.', bas, h.kad, coalesce(' (' || mt || ')', ''));
    end if;
  else
    ozet := format('%s: %s%s%s.', bas, k.ad, coalesce(' — ' || ilad, ''), coalesce(' · ' || mt, ''));
  end if;
  if il is not null and k.katilim_saat > 0 then
    insert into oyun.bildirimler(user_id, zaman, metin)
      select x.id, t, format('%s ilimizde: %s. %s saat içinde Devlet › Protokol ekranından katılabilirsin.', bas, k.ad, k.katilim_saat)
      from oyun.profiller x where x.il_id = il and x.id <> p.id and not x.yasakli;
    get diagnostics n = row_count;
  end if;
  perform oyun.olay('makam', ozet, il, p.parti_id, t);
  if k.nisan is not null or k.katilim_saat > 0 or k.kategori = 'Diplomasi' then
    perform oyun.gazete_ekle('duyuru', k.ad || coalesce(' — ' || ilad, '') || coalesce(' — ' || h.kad, ''), ozet || coalesce(' ' || k.aciklama, ''), null, t);
  end if;
  return public.resmi_program_panel();
end $function$;

do $yetki$
declare r record;
begin
  for r in select p.oid::regprocedure fn, n.nspname s from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where (n.nspname = 'oyun' and p.proname in ('gr_ayar', 'gr_sifatlar', 'gr_sifat', 'gr_ekip', 'gr_kisi', 'gr_tr', 'gr_ziyaret_ad', 'gr_baslik', 'gr_esnaf_mi', 'gr_esnaf_listesi',
              'gr_ziyaret_uygun', 'gr_sifat_gecerli', 'gr_cakisma', 'gr_oda_okur', 'gr_oda_yazar', 'gr_mesaj_trg', 'gr_metin', 'gr_saat', 'gr_engel', 'gr_ozet', 'gorusme_kapat', 'gorusme_tick'))
        or (n.nspname = 'public' and p.proname in ('gorusme_muhatap', 'gorusme_ekip', 'gorusme_muhataplar', 'gorusme_iste', 'gorusme_yanit', 'gorusme_karsi_yanit', 'gorusme_iptal',
              'gorusme_ziyaret_planla', 'gorusme_hatirlat', 'gorusme_gir', 'gorusme_talep_ilet', 'gorusme_talep_destek', 'gorusme_talep_yanit', 'gorusme_beyan',
              'gorusme_detay', 'gorusme_merkez', 'gorusme_ozet', 'gorusme_ziyaretler', 'gorusme_kapali_ayarla', 'mod_gorusme_kaldir')) loop
    execute format('revoke all on function %s from public, anon, authenticated', r.fn);
    if r.s = 'public' then execute format('grant execute on function %s to authenticated', r.fn); end if;
    execute format('grant execute on function %s to service_role', r.fn);
  end loop;
end $yetki$;
