-- 2026-12-20: Bakan yardımcısına yetki devri (Destek #2965 önerisi; valideki 17.12 sistemiyle aynı mantık).
-- Bakan, makam ajandasından izin verirse yardımcısı bakanlık masasında bakan adına şunları yapar:
--   icraat başlatma, etkinlik düzenleme, saha ziyareti, bakanlık açıklaması ve Kürsü'de bakanlık hesabından paylaşım.
-- Devredilmeyenler: politika (vergi, faiz vb.) ayarı, ek ödenek isteme/geri çekme, Hazine'ye iade ve ödenek aktarma,
--   haftalık görev ödülü, bakanlık adına dava ve hukuk işleri, İçişleri'nin gözaltı/tutuklama/vali atama/soruşturma yetkileri,
--   istifa ve yardımcı atama. Yardımcının her işlemi bakana bildirilir; bakan yetkiyi istediği an geri alır.
-- Bakan değişirse yetki kendiliğinden geçersizdir (yardımcı ancak görevdeki bakanın yardımcısıysa yetkili sayılır).
-- Mağaza güncellemesi gerekmez: masa sunucunun döndürdüğü `yetki` alanına göre açılır.
alter table oyun.makam_yardimci add column if not exists yetki_devri timestamptz;

-- Bakanın yetki verdiği yardımcı mı?
create or replace function oyun.bakan_yrd_yetkili(u uuid, p_kod text)
 returns boolean language sql stable set search_path to ''
as $$
  select u is not null and exists (
    select 1 from oyun.makam_yardimci y
     where y.user_id = u and y.tur = 'bakan' and y.bakanlik = p_kod and y.bitis is null and y.yetki_devri is not null
       and y.amir = oyun.makam_yrd_amir('bakan', p_kod, null)
       and exists (select 1 from oyun.bakanliklar b where b.kod = p_kod and b.aktif))
$$;

-- Masa işlemleri için geniş yetki: bakan / vekâlet / yetkili yardımcı. (oyun.bm_yetki değişmez; İçişleri ve hukuk yetkileri bakanda kalır.)
create or replace function oyun.bm_yetki_genis(u uuid, p_kod text)
 returns text language sql stable set search_path to ''
as $$
  select coalesce(oyun.bm_yetki(u, p_kod), case when oyun.bakan_yrd_yetkili(u, p_kod) then 'yardimci' end)
$$;

-- Gazete/olay imzası
create or replace function oyun.bm_imza(p_yetki text, p_bk text, p_kad text)
 returns text language sql immutable set search_path to ''
as $$
  select case p_yetki
    when 'vekalet' then p_bk || ' vekâleten ' || p_kad
    when 'yardimci' then replace(p_bk, 'Bakanlığı', 'Bakanı') || ' adına Bakan Yardımcısı ' || p_kad
    else replace(p_bk, 'Bakanlığı', 'Bakanı') || ' ' || p_kad end
$$;

-- Yetkili yardımcının işlemini bakana bildirir (bakanın kendisi ya da vekâlet ise sessiz).
create or replace function oyun.bakan_yrd_islem_bildir(u uuid, p_kod text, p_ne text)
 returns void language plpgsql security definer set search_path to ''
as $$
declare amir uuid;
begin
  if oyun.bm_yetki(u, p_kod) is not null or not oyun.bakan_yrd_yetkili(u, p_kod) then return; end if;
  amir := oyun.makam_yrd_amir('bakan', p_kod, null);
  if amir is null then return; end if;
  perform oyun.bildir(amir, format('Bakan yardımcın %s verdiğin yetkiyle işlem yaptı: %s.', oyun.kad(u), p_ne), oyun.simdi());
end $$;

-- Yetki ver / geri al
create or replace function oyun.bakan_yrd_yetki_ayarla(u uuid, p_kod text, p_ver boolean, p_unvan text, t timestamptz)
 returns void language plpgsql security definer set search_path to ''
as $$
declare y oyun.makam_yardimci; ad text;
begin
  if p_kod is null then raise exception 'Bakanlığın bulunamadı.'; end if;
  select * into y from oyun.makam_yardimci x where x.bitis is null and x.tur = 'bakan' and x.bakanlik = p_kod and x.amir = u for update;
  if y.id is null then raise exception 'Şu anda yardımcın yok.'; end if;
  ad := oyun.makam_yrd_ad('bakan', p_kod, null);
  if p_ver then
    if y.yetki_devri is not null then raise exception 'Yardımcın zaten yetkili.'; end if;
    update oyun.makam_yardimci set yetki_devri = t where id = y.id;
    perform oyun.bildir(y.user_id, format('%s %s sana bakanlık yetkilerini kullanma izni verdi. Yönetim › Bakanlık masasından bakan adına icraat başlatabilir, etkinlik düzenleyebilir, saha ziyareti ve bakanlık açıklaması yapabilir, Kürsü''de bakanlık hesabından paylaşabilirsin. Her işlemin bakana bildirilir.', p_unvan, oyun.kad(u)), t);
    perform oyun.olay('makam', format('%s %s, %s %s adlı oyuncuya bakanlık yetkilerini kullanma izni verdi.', p_unvan, oyun.kad(u), ad, oyun.kad(y.user_id)), null, null, t);
  else
    if y.yetki_devri is null then raise exception 'Yardımcında zaten yetki yok.'; end if;
    update oyun.makam_yardimci set yetki_devri = null where id = y.id;
    perform oyun.bildir(y.user_id, format('%s %s sana verdiği bakanlık yetkilerini geri aldı. Bakan yardımcılığı görevin sürüyor.', p_unvan, oyun.kad(u)), t);
    perform oyun.olay('makam', format('%s %s, %s %s adlı oyuncuya verdiği bakanlık yetkilerini geri aldı.', p_unvan, oyun.kad(u), ad, oyun.kad(y.user_id)), null, null, t);
  end if;
end $$;

-- Yardımcının Yönetim ekranı için: hangi bakanlığın yardımcısı, yetkisi var mı?
create or replace function public.bakan_yrd_masam()
 returns jsonb language plpgsql stable security definer set search_path to ''
as $$
declare p oyun.profiller := oyun.profilim();
begin
  return coalesce((select jsonb_agg(jsonb_build_object('kod', b.kod, 'ad', b.ad, 'unvan', oyun.makam_yrd_ad('bakan', b.kod, null),
                     'yetkili', oyun.bakan_yrd_yetkili(p.id, b.kod), 'bakan', oyun.kad(y.amir), 'yetki_tarihi', y.yetki_devri))
    from oyun.makam_yardimci y join oyun.bakanliklar b on b.kod = y.bakanlik
   where y.user_id = p.id and y.tur = 'bakan' and y.bitis is null and y.amir = oyun.makam_yrd_amir('bakan', y.bakanlik, null)), '[]'::jsonb);
end $$;

-- Makam ajandası satırları
insert into oyun.resmi_program_tur(kod, makam, kategori, ad, aciklama, sira, bekleme_saat, kaynak, maliyet, il_mod, hedef, katilim_saat, etki, il_etki, kidem_yapan, kidem_hedef, kidem_katilim, nisan, secenekler, metin_ipucu)
values
 ('bk_yrd_yetki_ver', 'bakan', 'Kabul', 'Bakan yardımcısına yetki ver',
  'Yardımcın senin adına bakanlık masasını kullanabilir: icraat başlatma, etkinlik düzenleme, saha ziyareti, bakanlık açıklaması ve Kürsü''de bakanlık hesabından paylaşım. Harcamalar bakanlık kasasından çıkar, bekleme süreleri ortaktır. Politika ayarı, ek ödenek, Hazine''ye iade, dava ve hukuk işleri ile istifa sende kalır. Yaptığı her işlem sana bildirilir; yetkiyi istediğin an geri alabilirsin.',
  92, 0, 'yok', 0, 'yok', false, 0, '{}'::jsonb, '{}'::jsonb, 0, 0, 0, null, '["Evet, yetki ver"]'::jsonb, null),
 ('bk_yrd_yetki_geri', 'bakan', 'Kabul', 'Bakan yardımcısının yetkisini geri al',
  'Yardımcın görevde kalır ama bakanlık masasında senin adına işlem yapamaz.',
  93, 0, 'yok', 0, 'yok', false, 0, '{}'::jsonb, '{}'::jsonb, 0, 0, 0, null, '["Evet, yetkiyi geri al"]'::jsonb, null)
on conflict (kod) do update set makam = excluded.makam, kategori = excluded.kategori, ad = excluded.ad, aciklama = excluded.aciklama, sira = excluded.sira,
  bekleme_saat = excluded.bekleme_saat, hedef = excluded.hedef, secenekler = excluded.secenekler;

update oyun.resmi_program_tur set aciklama = 'Bir oyuncuya bakan yardımcılığı teklif edersin. Kabul ederse göreve başlar: günlük maaş alır, bakanlığına gelen CİMER başvurularını yanıtlayabilir, kabul ve saha ziyareti yapabilir. İstersen sonradan ona bakanlık masasını senin adına kullanma izni de verebilirsin. Başka görevi olmayan bir oyuncu seçmelisin.'
 where kod = 'bk_yrd_ata';

-- Görünürlük: "yetki ver" yalnız yetkisiz bir yardımcı varken, "geri al" yalnız yetkili yardımcı varken.
create or replace function oyun.rp_gorunur(p_kod text, p_makam text, p_bakanlik text, p_il smallint)
 returns boolean language sql stable set search_path to ''
as $$
  select case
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
$$;

-- Kürsü: yetkili bakan yardımcısı bakanlık hesabından yazar
do $do$
declare d text; y text;
begin
  d := pg_get_functiondef('oyun.kursu_kurum_yetkileri(uuid)'::regprocedure);
  if position('BK_YRD_KURSU' in d) = 0 then
    y := replace(d, E'  union all\n  select ''valilik''::text,',
      E'  union all /*BK_YRD_KURSU: bakanın yetki verdiği yardımcı*/\n'
      || E'  select ''bakanlik''::text, y.bakanlik::text, coalesce(b.ad, y.bakanlik || '' Bakanlığı''), ''Bakan Yardımcısı''::text\n'
      || E'  from oyun.makam_yardimci y left join oyun.bakanliklar b on b.kod=y.bakanlik\n'
      || E'  where y.user_id=p_user and y.tur=''bakan'' and y.bitis is null and oyun.bakan_yrd_yetkili(p_user, y.bakanlik)\n'
      || E'    and not exists (select 1 from oyun.makamlar m where m.user_id=p_user and m.tur=''bakan'' and m.bakanlik=y.bakanlik and m.bit is null)\n'
      || E'  union all\n  select ''valilik''::text,');
    if y = d then raise exception 'kursu_kurum_yetkileri: valilik satırı bulunamadı'; end if;
    execute y;
  end if;

  -- Ajanda yönlendiricisi
  d := pg_get_functiondef('public.resmi_program_yap(text,integer,text,text)'::regprocedure);
  if position('BK_YRD_YETKI' in d) = 0 then
    y := replace(d, E'  if k.kod in (''vl_yrd_yetki_ver'', ''vl_yrd_yetki_geri'') then /*VL_YRD_YETKI*/\n',
      E'  if k.kod in (''bk_yrd_yetki_ver'', ''bk_yrd_yetki_geri'') then /*BK_YRD_YETKI*/\n'
      || E'    if p_metin is null or not (k.secenekler ? p_metin) then raise exception ''Listeden bir seçim yapmalısın.''; end if;\n'
      || E'    perform oyun.bakan_yrd_yetki_ayarla(p.id, r.bakanlik, k.kod = ''bk_yrd_yetki_ver'', r.unvan, t);\n'
      || E'    return public.resmi_program_panel();\n  end if;\n'
      || E'  if k.kod in (''vl_yrd_yetki_ver'', ''vl_yrd_yetki_geri'') then /*VL_YRD_YETKI*/\n');
    if y = d then raise exception 'resmi_program_yap: VL_YRD_YETKI satırı bulunamadı'; end if;
    execute y;
  end if;

  -- Bakanlık masası: yardımcı masayı yetkili görür; politika ayarları bakanda kalır
  d := pg_get_functiondef('public.bakanlik_masasi(text)'::regprocedure);
  if position('bm_yetki_genis' in d) = 0 then
    y := replace(d, 'yetki := oyun.bm_yetki(p.id, b.kod);', 'yetki := oyun.bm_yetki_genis(p.id, b.kod);');
    if y = d then raise exception 'bakanlik_masasi: yetki satırı bulunamadı'; end if;
    d := y;
    y := replace(d, E'''politikalar'', case when yetki is not null then', E'''politikalar'', case when yetki in (''bakan'', ''vekalet'') then');
    if y = d then raise exception 'bakanlik_masasi: politika satırı bulunamadı'; end if;
    execute y;
  end if;

  -- Açıklama
  d := pg_get_functiondef('public.bakanlik_aciklama_yap(text,text,text)'::regprocedure);
  if position('bm_yetki_genis' in d) = 0 then
    y := replace(d, 'yetki := oyun.bm_yetki(p.id, p_kod);', 'yetki := oyun.bm_yetki_genis(p.id, p_kod);');
    if y = d then raise exception 'bakanlik_aciklama_yap: yetki satırı bulunamadı'; end if;
    d := y;
    y := replace(d, 'yalnız bakan (bakan yoksa yürütme vekâleten) yapabilir.', 'yalnız bakan, yetki verdiği bakan yardımcısı ya da (bakan yoksa) yürütme vekâleten yapabilir.');
    d := y;
    y := replace(d, E'case when yetki = ''vekalet'' then ''Vekâleten '' || p.kad else replace(bk, ''Bakanlığı'', ''Bakanı'') || '' '' || p.kad end',
      E'case when yetki = ''vekalet'' then ''Vekâleten '' || p.kad else oyun.bm_imza(yetki, bk, p.kad) end');
    if y = d then raise exception 'bakanlik_aciklama_yap: imza satırı bulunamadı'; end if;
    d := y;
    y := replace(d, E'  return public.bakanlik_masasi(p_kod);\nend',
      E'  perform oyun.bakan_yrd_islem_bildir(p.id, p_kod, ''bakanlık açıklaması ('' || b || '')'');\n  return public.bakanlik_masasi(p_kod);\nend');
    if y = d then raise exception 'bakanlik_aciklama_yap: dönüş satırı bulunamadı'; end if;
    execute y;
  end if;

  -- Etkinlik
  d := pg_get_functiondef('public.bakanlik_etkinlik_duzenle(text,integer,text)'::regprocedure);
  if position('bm_yetki_genis' in d) = 0 then
    y := replace(d, 'yetki := oyun.bm_yetki(p.id, et.bakanlik);', 'yetki := oyun.bm_yetki_genis(p.id, et.bakanlik);');
    if y = d then raise exception 'bakanlik_etkinlik_duzenle: yetki satırı bulunamadı'; end if;
    d := y;
    y := replace(d, 'yalnız ilgili bakan (bakan yoksa yürütme vekâleten) düzenleyebilir.', 'yalnız ilgili bakan, yetki verdiği bakan yardımcısı ya da (bakan yoksa) yürütme vekâleten düzenleyebilir.');
    d := y;
    y := replace(d, E'unvan := case when yetki = ''vekalet'' then bk || '' vekâleten '' || p.kad else replace(bk, ''Bakanlığı'', ''Bakanı'') || '' '' || p.kad end;',
      E'unvan := oyun.bm_imza(yetki, bk, p.kad);');
    if y = d then raise exception 'bakanlik_etkinlik_duzenle: unvan satırı bulunamadı'; end if;
    d := y;
    y := replace(d, E'  return public.bakanlik_masasi(et.bakanlik) || jsonb_build_object(',
      E'  perform oyun.bakan_yrd_islem_bildir(p.id, et.bakanlik, ''etkinlik ('' || et.ad || coalesce('', '' || ilad, '''') || '', bakanlık kasasından'' || '')'');\n  return public.bakanlik_masasi(et.bakanlik) || jsonb_build_object(');
    if y = d then raise exception 'bakanlik_etkinlik_duzenle: dönüş satırı bulunamadı'; end if;
    execute y;
  end if;

  -- Saha ziyareti
  d := pg_get_functiondef('public.bakanlik_saha_ziyareti(text,integer,text)'::regprocedure);
  if position('bm_yetki_genis' in d) = 0 then
    y := replace(d, 'yetki := oyun.bm_yetki(p.id, p_kod);', 'yetki := oyun.bm_yetki_genis(p.id, p_kod);');
    if y = d then raise exception 'bakanlik_saha_ziyareti: yetki satırı bulunamadı'; end if;
    d := y;
    y := replace(d, 'yalnız bakan (bakan yoksa yürütme vekâleten) yapabilir.', 'yalnız bakan, yetki verdiği bakan yardımcısı ya da (bakan yoksa) yürütme vekâleten yapabilir.');
    d := y;
    y := replace(d, E'unvan := case when yetki = ''vekalet'' then bk || '' vekâleten '' || p.kad else replace(bk, ''Bakanlığı'', ''Bakanı'') || '' '' || p.kad end;',
      E'unvan := oyun.bm_imza(yetki, bk, p.kad);');
    if y = d then raise exception 'bakanlik_saha_ziyareti: unvan satırı bulunamadı'; end if;
    d := y;
    y := replace(d, E'  return public.bakanlik_masasi(p_kod);\nend',
      E'  perform oyun.bakan_yrd_islem_bildir(p.id, p_kod, ''saha ziyareti ('' || ilad || '', bakanlık kasasından)'');\n  return public.bakanlik_masasi(p_kod);\nend');
    if y = d then raise exception 'bakanlik_saha_ziyareti: dönüş satırı bulunamadı'; end if;
    execute y;
  end if;

  -- İcraat
  d := pg_get_functiondef('public.icraat_yap(text,integer)'::regprocedure);
  if position('BK_YRD_ICRAAT' in d) = 0 then
    y := replace(d, 'vekalet_mi boolean := false;', 'vekalet_mi boolean := false; yrd_mi boolean := false; /*BK_YRD_ICRAAT*/');
    if y = d then raise exception 'icraat_yap: değişken satırı bulunamadı'; end if;
    d := y;
    y := replace(d, E'  if m.id is null and not vekalet_mi then raise exception ''Bu icraatı yalnızca ilgili bakan yapabilir; bakanlık boşsa cumhurbaşkanı vekâleten yapar.''; end if;',
      E'  yrd_mi := m.id is null and not vekalet_mi and oyun.bakan_yrd_yetkili(p.id, i.bakanlik);\n'
      || E'  if m.id is null and not vekalet_mi and not yrd_mi then raise exception ''Bu icraatı yalnızca ilgili bakan ya da yetki verdiği bakan yardımcısı yapabilir; bakanlık boşsa cumhurbaşkanı vekâleten yapar.''; end if;');
    if y = d then raise exception 'icraat_yap: yetki satırı bulunamadı'; end if;
    d := y;
    y := replace(d, E'case when vekalet_mi then bk || '' vekâleten Cumhurbaşkanı'' else',
      E'case when yrd_mi then replace(bk, ''Bakanlığı'', ''Bakanı'') || '' adına Bakan Yardımcısı'' when vekalet_mi then bk || '' vekâleten Cumhurbaşkanı'' else');
    if y = d then raise exception 'icraat_yap: gazete imzası bulunamadı'; end if;
    d := y;
    y := replace(d, E'case when vekalet_mi then ''Cumhurbaşkanı '' || p.kad',
      E'case when yrd_mi then replace(bk, ''Bakanlığı'', ''Bakanı'') || '' adına Bakan Yardımcısı '' || p.kad when vekalet_mi then ''Cumhurbaşkanı '' || p.kad');
    if y = d then raise exception 'icraat_yap: olay imzası bulunamadı'; end if;
    d := y;
    y := replace(d, E'  return public.bakanlik_paneli();\nend',
      E'  if yrd_mi then perform oyun.bakan_yrd_islem_bildir(p.id, i.bakanlik, ''icraat ('' || i.ad || coalesce('', '' || ilad, '''') || '', '' || i.maliyet || '' milyar ₺ bakanlık kasasından)''); end if;\n  return public.bakanlik_paneli();\nend');
    if y = d then raise exception 'icraat_yap: dönüş satırı bulunamadı'; end if;
    execute y;
  end if;
end $do$;

do $yetki$
declare r record;
begin
  for r in select p.oid::regprocedure fn, n.nspname s from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where (n.nspname = 'oyun' and p.proname in ('bakan_yrd_yetkili', 'bm_yetki_genis', 'bm_imza', 'bakan_yrd_islem_bildir', 'bakan_yrd_yetki_ayarla'))
        or (n.nspname = 'public' and p.proname = 'bakan_yrd_masam') loop
    execute format('revoke all on function %s from public, anon, authenticated', r.fn);
    if r.s = 'public' then execute format('grant execute on function %s to authenticated, service_role', r.fn); end if;
  end loop;
end $yetki$;
