-- 2026-12-17: Vali yardımcısına yetki devri. Vali izin verirse yardımcısı ilin valilik yetkilerini kullanır:
-- toplantı ve gösteri yasağı (koyma/kaldırma), etkinlik saati kaydırma, il yatırım programı, il festivali, teşvik ili,
-- valilik duyurusu ve takdir belgesi. İzin valinin makam ajandasından verilir ve geri alınır (mağaza güncellemesi gerekmez:
-- Valilik › Yetkiler sekmesi sunucudan gelen `vali` alanına göre açılır).
-- Devredilmeyenler: valilikten istifa, il emri, ödenek talebi, il kurulu, vali görevleri/karne, himaye. Kotalar il bazında ortaktır.
alter table oyun.makam_yardimci add column if not exists yetki_devri timestamptz;

-- Yetkili vali yardımcısının bağlı olduğu valinin atama kaydı (izin yoksa boş).
create or replace function oyun.vali_yrd_yetki_atama(u uuid)
 returns oyun.icisleri_atama language sql stable set search_path to ''
as $$
  select a from oyun.makam_yardimci y
    join oyun.icisleri_atama a on a.tur = 'vali' and a.il_id = y.il_id and a.hedef = y.amir and a.durum = 'aktif' and (a.bitis is null or a.bitis > oyun.simdi())
   where y.user_id = u and y.tur = 'vali' and y.bitis is null and y.yetki_devri is not null
   order by a.id desc limit 1
$$;
-- Valilik yetkisini kullanabilen kişi için atama: vali ise kendi ataması, yetkili yardımcı ise valisinin ataması.
create or replace function oyun.vali_yetki_atama(u uuid)
 returns oyun.icisleri_atama language plpgsql stable set search_path to ''
as $$
declare x oyun.icisleri_atama := oyun.vali_atama(u);
begin
  if x.id is null then x := oyun.vali_yrd_yetki_atama(u); end if;
  return x;
end $$;
revoke all on function oyun.vali_yrd_yetki_atama(uuid), oyun.vali_yetki_atama(uuid) from public, anon, authenticated;

-- Makam ajandası: valinin yetki verme / geri alma satırları
insert into oyun.resmi_program_tur(kod, makam, kategori, ad, aciklama, sira, bekleme_saat, kaynak, maliyet, il_mod, hedef, katilim_saat, etki, il_etki, kidem_yapan, kidem_hedef, kidem_katilim, nisan, secenekler, metin_ipucu)
values
 ('vl_yrd_yetki_ver', 'vali', 'Kabul', 'Vali yardımcısına yetki ver',
  'Yardımcın senin adına valilik yetkilerini kullanabilir: toplantı yasağı koyma ve kaldırma, etkinlik saati değiştirme, il yatırım programı, festival, teşvik ili, valilik duyurusu ve takdir belgesi. Harcamalar valilik ödeneğinden çıkar, kotalar ortaktır. Yaptığı her işlem sana bildirilir; yetkiyi istediğin an geri alabilirsin.',
  92, 0, 'yok', 0, 'yok', false, 0, '{}'::jsonb, '{}'::jsonb, 0, 0, 0, null, '["Evet, yetki ver"]'::jsonb, null),
 ('vl_yrd_yetki_geri', 'vali', 'Kabul', 'Vali yardımcısının yetkisini geri al',
  'Yardımcın görevde kalır ama valilik yetkilerini artık kullanamaz.',
  93, 0, 'yok', 0, 'yok', false, 0, '{}'::jsonb, '{}'::jsonb, 0, 0, 0, null, '["Evet, yetkiyi geri al"]'::jsonb, null)
on conflict (kod) do update set makam = excluded.makam, kategori = excluded.kategori, ad = excluded.ad, aciklama = excluded.aciklama, sira = excluded.sira,
  bekleme_saat = excluded.bekleme_saat, hedef = excluded.hedef, secenekler = excluded.secenekler;

update oyun.resmi_program_tur set aciklama = 'Partisiz bir oyuncuya vali yardımcılığı teklif edersin. Kabul ederse göreve başlar: günlük maaş alır, valiliğe gelen CİMER başvurularını yanıtlayabilir, kabul ve ilçe ziyareti yapabilir. İstersen sonradan ona valilik yetkilerini kullanma izni de verebilirsin. Başka görevi olmayan bir oyuncu seçmelisin.'
 where kod = 'vl_yrd_ata';

-- Görünürlük: "yetki ver" yalnız yetkisiz bir yardımcı varken, "geri al" yalnız yetkili bir yardımcı varken görünür.
create or replace function oyun.rp_gorunur(p_kod text, p_makam text, p_bakanlik text, p_il smallint)
 returns boolean language sql stable set search_path to ''
as $$
  select case
    when p_kod in ('vl_yrd_yetki_ver', 'vl_yrd_yetki_geri') then
      exists (select 1 from oyun.makam_yardimci y where y.bitis is null and y.tur = 'vali' and y.il_id = p_il
                and y.amir = oyun.makam_yrd_amir(y.tur, y.bakanlik, y.il_id)
                and (y.yetki_devri is not null) = (p_kod = 'vl_yrd_yetki_geri'))
    when p_kod !~ '_yrd_(ata|al)$' then true
    else exists (select 1 from oyun.makam_yardimci y where y.bitis is null and y.tur = p_makam
                  and y.bakanlik is not distinct from case when p_makam = 'bakan' then p_bakanlik end
                  and y.il_id is not distinct from case when p_makam <> 'bakan' then p_il end
                  and y.amir = oyun.makam_yrd_amir(y.tur, y.bakanlik, y.il_id)) = (p_kod ~ '_al$') end
$$;

-- Yetki ver / geri al işlemi
create or replace function oyun.vali_yrd_yetki_ayarla(u uuid, p_il smallint, p_ver boolean, p_unvan text, t timestamptz)
 returns void language plpgsql security definer set search_path to ''
as $$
declare y oyun.makam_yardimci; ad text;
begin
  select * into y from oyun.makam_yardimci x where x.bitis is null and x.tur = 'vali' and x.il_id = p_il and x.amir = u for update;
  if y.id is null then raise exception 'Şu anda yardımcın yok.'; end if;
  ad := oyun.makam_yrd_ad('vali', null, p_il);
  if p_ver then
    if y.yetki_devri is not null then raise exception 'Yardımcın zaten yetkili.'; end if;
    update oyun.makam_yardimci set yetki_devri = t where id = y.id;
    perform oyun.bildir(y.user_id, format('%s %s sana valilik yetkilerini kullanma izni verdi. Valilik ekranındaki Yetkiler sekmesinden toplantı yasağı, il yatırım programı, festival ve teşvik ili işlemlerini vali adına yapabilirsin. Her işlemin valiye bildirilir.', p_unvan, oyun.kad(u)), t);
    perform oyun.olay('makam', format('%s %s, %s %s adlı oyuncuya valilik yetkilerini kullanma izni verdi.', p_unvan, oyun.kad(u), ad, oyun.kad(y.user_id)), p_il, null, t);
  else
    if y.yetki_devri is null then raise exception 'Yardımcında zaten yetki yok.'; end if;
    update oyun.makam_yardimci set yetki_devri = null where id = y.id;
    perform oyun.bildir(y.user_id, format('%s %s sana verdiği valilik yetkilerini geri aldı. Vali yardımcılığı görevin sürüyor.', p_unvan, oyun.kad(u)), t);
    perform oyun.olay('makam', format('%s %s, %s %s adlı oyuncuya verdiği valilik yetkilerini geri aldı.', p_unvan, oyun.kad(u), ad, oyun.kad(y.user_id)), p_il, null, t);
  end if;
end $$;
revoke all on function oyun.vali_yrd_yetki_ayarla(uuid, smallint, boolean, text, timestamptz) from public, anon, authenticated;

-- Yetkili yardımcının yaptığı işlemi valiye bildirir.
create or replace function oyun.vali_yrd_islem_bildir(u uuid, p_ne text)
 returns void language plpgsql security definer set search_path to ''
as $$
declare x oyun.icisleri_atama;
begin
  if (oyun.vali_atama(u)).id is not null then return; end if;
  x := oyun.vali_yrd_yetki_atama(u);
  if x.id is null then return; end if;
  perform oyun.bildir(x.hedef, format('Vali yardımcın %s verdiğin yetkiyle işlem yaptı: %s.', oyun.kad(u), p_ne), oyun.simdi());
end $$;
revoke all on function oyun.vali_yrd_islem_bildir(uuid, text) from public, anon, authenticated;

do $do$
declare d text; y text;
begin
  -- Ajanda yönlendiricisi: yeni kodlar
  d := pg_get_functiondef('public.resmi_program_yap(text,integer,text,text)'::regprocedure);
  if position('VL_YRD_YETKI' in d) = 0 then
    y := replace(d, E'  if k.kod ~ ''^(bk|bl|vl)_yrd_(ata|al)$|^(by|ly|vy)_istifa$'' then /*RP_OZEL*/\n',
      E'  if k.kod in (''vl_yrd_yetki_ver'', ''vl_yrd_yetki_geri'') then /*VL_YRD_YETKI*/\n'
      || E'    if p_metin is null or not (k.secenekler ? p_metin) then raise exception ''Listeden bir seçim yapmalısın.''; end if;\n'
      || E'    perform oyun.vali_yrd_yetki_ayarla(p.id, r.il_id, k.kod = ''vl_yrd_yetki_ver'', r.unvan, t);\n'
      || E'    return public.resmi_program_panel();\n  end if;\n'
      || E'  if k.kod ~ ''^(bk|bl|vl)_yrd_(ata|al)$|^(by|ly|vy)_istifa$'' then /*RP_OZEL*/\n');
    if y = d then raise exception 'resmi_program_yap: RP_OZEL satırı bulunamadı'; end if;
    execute y;
  end if;

  -- Valilik yetkileri (Yetkiler sekmesi)
  d := pg_get_functiondef('oyun.vyt_islem(uuid,text,jsonb)'::regprocedure);
  if position('vali_yetki_atama' in d) = 0 then
    y := replace(d, 'x oyun.icisleri_atama := oyun.vali_atama(u);', 'x oyun.icisleri_atama := oyun.vali_yetki_atama(u);');
    if y = d then raise exception 'vyt_islem: atama satırı bulunamadı'; end if;
    d := y;
    y := replace(d, 'Bu yetki yalnız görevdeki valilerindir.', 'Bu yetki yalnız görevdeki valilerin ve valinin yetki verdiği vali yardımcılarınındır.');
    if y = d then raise exception 'vyt_islem: yetki mesajı bulunamadı'; end if;
    execute y;
  end if;
  d := pg_get_functiondef('public.vali_yetki_durum()'::regprocedure);
  if position('vali_yetki_atama' in d) = 0 then
    y := replace(d, 'x oyun.icisleri_atama := oyun.vali_atama(u);', 'x oyun.icisleri_atama := oyun.vali_yetki_atama(u);');
    if y = d then raise exception 'vali_yetki_durum: atama satırı bulunamadı'; end if;
    d := y;
    y := replace(d, E'''vali'', x.id is not null, ', E'''vali'', x.id is not null, ''yardimci'', x.id is not null and x.hedef <> u, ');
    if y = d then raise exception 'vali_yetki_durum: vali alanı bulunamadı'; end if;
    execute y;
  end if;
  -- Duyuru ve takdir belgesi
  d := pg_get_functiondef('public.vali_yetki_masa()'::regprocedure);
  if position('vali_yetki_atama' in d) = 0 then
    y := replace(d, 'x := oyun.vali_atama(p.id);', 'x := oyun.vali_yetki_atama(p.id);');
    if y = d then raise exception 'vali_yetki_masa: atama satırı bulunamadı'; end if;
    execute y;
  end if;
  d := pg_get_functiondef('public.vali_duyuru_yap(text,text)'::regprocedure);
  if position('vali_yetki_atama' in d) = 0 then
    y := replace(d, 'x := oyun.vali_atama(p.id);', 'x := oyun.vali_yetki_atama(p.id);');
    if y = d then raise exception 'vali_duyuru_yap: atama satırı bulunamadı'; end if;
    d := y;
    y := replace(d, E'  return public.vali_yetki_masa() || jsonb_build_object(''alici'', n);', E'  perform oyun.vali_yrd_islem_bildir(p.id, ''valilik duyurusu ('' || b || '')'');\n  return public.vali_yetki_masa() || jsonb_build_object(''alici'', n);');
    if y = d then raise exception 'vali_duyuru_yap: dönüş satırı bulunamadı'; end if;
    d := y;
    y := replace(d, 'Valilik duyurusunu yalnız ilin valisi yapar.', 'Valilik duyurusunu ilin valisi ya da yetki verdiği yardımcısı yapar.');
    execute y;
  end if;
  d := pg_get_functiondef('public.vali_takdir_ver(text,text,text)'::regprocedure);
  if position('vali_yetki_atama' in d) = 0 then
    y := replace(d, 'x := oyun.vali_atama(p.id);', 'x := oyun.vali_yetki_atama(p.id);');
    if y = d then raise exception 'vali_takdir_ver: atama satırı bulunamadı'; end if;
    d := y;
    y := replace(d, E'  return public.vali_yetki_masa();\nend', E'  perform oyun.vali_yrd_islem_bildir(p.id, ''takdir belgesi ('' || had || '')'');\n  return public.vali_yetki_masa();\nend');
    if y = d then raise exception 'vali_takdir_ver: dönüş satırı bulunamadı'; end if;
    d := y;
    y := replace(d, 'Takdir belgesini yalnız ilin valisi verir.', 'Takdir belgesini ilin valisi ya da yetki verdiği yardımcısı verir.');
    execute y;
  end if;
end $do$;

-- Yetkiler sekmesi işlemleri: yardımcı yaptıysa valiye bildir (itiraz ve bakanın yasak kaldırması hariç).
create or replace function public.vali_yetki(p_islem text, p_veri jsonb default '{}'::jsonb)
 returns jsonb language plpgsql security definer set search_path to ''
as $$
declare p oyun.profiller := oyun.profilim(); v jsonb := coalesce(p_veri, '{}'::jsonb); r jsonb;
begin
  if jsonb_typeof(v) <> 'object' then raise exception 'Veri hatalı.'; end if;
  r := oyun.vyt_islem(p.id, p_islem, v);
  if p_islem in ('yasak_koy', 'yasak_kaldir', 'etkinlik_kaydir', 'proje_baslat', 'proje_ode', 'festival', 'tesvik') then
    perform oyun.vali_yrd_islem_bildir(p.id, case p_islem
      when 'yasak_koy' then format('%s saatlik toplantı ve gösteri yasağı', v ->> 'saat')
      when 'yasak_kaldir' then 'toplantı yasağını kaldırma'
      when 'etkinlik_kaydir' then 'bir etkinliğin saatini değiştirme'
      when 'proje_baslat' then 'il yatırım programı başlatma (valilik ödeneğinden)'
      when 'proje_ode' then 'il yatırım programı hakediş ödemesi (valilik ödeneğinden)'
      when 'festival' then format('il festivali (%s, valilik ödeneğinden)', v ->> 'ad')
      else 'teşvik ili ilanı' end);
  end if;
  return r;
end $$;
