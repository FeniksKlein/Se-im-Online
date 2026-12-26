-- 26.12.2026 (Destek #3725, #3719, #3727, #3723 · Ercan onayı): grup düşmesi, kapatma oylamasında girmeyen ortak, davayı geri çekme, aday desteği anketi.

-- ===== 1) Vekil sayısı grup sınırının altına düşen partinin grup başkanvekilliği (3 gün süre) =====
create table if not exists oyun.grup_dusme(parti_id bigint primary key references oyun.partiler(id) on delete cascade, bas timestamptz not null, bit timestamptz not null);
alter table oyun.grup_dusme enable row level security;
revoke all on oyun.grup_dusme from public, anon, authenticated;
create or replace function oyun.grup_dusme_tick(t timestamp with time zone) returns int language plpgsql set search_path = '' as $f$
declare r record; m record; g oyun.grup_dusme; n int := 0; esik int := oyun.grup_esigi(oyun.dolu_sandalye()); pk text;
begin
  -- Sayısını toparlayan ya da görevlisi kalmayan partinin süresi silinir.
  for r in select d.parti_id from oyun.grup_dusme d where exists (select 1 from oyun.gruplar_canli() c where c.parti_id = d.parti_id)
             or not exists (select 1 from oyun.makamlar x where x.tur = 'grup_bskv' and x.bit is null and oyun.aktif_mv_parti(x.user_id) = d.parti_id) loop
    delete from oyun.grup_dusme where parti_id = r.parti_id;
    insert into oyun.bildirimler(user_id, zaman, metin)
      select x.user_id, t, format('Partin yeniden en az %s milletvekiline ulaştı. Grup başkanvekilliği görevin sürüyor.', esik)
        from oyun.makamlar x where x.tur = 'grup_bskv' and x.bit is null and oyun.aktif_mv_parti(x.user_id) = r.parti_id;
  end loop;
  for r in select distinct oyun.aktif_mv_parti(x.user_id) pid from oyun.makamlar x where x.tur = 'grup_bskv' and x.bit is null loop
    continue when r.pid is null or exists (select 1 from oyun.gruplar_canli() c where c.parti_id = r.pid);
    select kisa into pk from oyun.partiler where id = r.pid;
    select * into g from oyun.grup_dusme where parti_id = r.pid;
    if g.parti_id is null then
      insert into oyun.grup_dusme(parti_id, bas, bit) values (r.pid, t, t + interval '3 days');
      insert into oyun.bildirimler(user_id, zaman, metin)
        select distinct u, t, format('%s Meclis''te %s milletvekilinin altında. Sayı %s tarihine kadar yeniden %s olmazsa partinin Meclis grubu düşer ve grup başkanvekillikleri sona erer.', pk, esik, oyun.tr_tarih_saat(t + interval '3 days'), esik)
          from (select x.user_id u from oyun.makamlar x where x.tur = 'grup_bskv' and x.bit is null and oyun.aktif_mv_parti(x.user_id) = r.pid
                union select gb from oyun.partiler where id = r.pid and gb is not null) q;
    elsif t >= g.bit then
      for m in select x.id, x.user_id from oyun.makamlar x where x.tur = 'grup_bskv' and x.bit is null and oyun.aktif_mv_parti(x.user_id) = r.pid loop
        perform oyun.makam_bitir(m.id, t, 'grup_dustu');
        perform oyun.bildir(m.user_id, format('%s üç gün içinde %s milletvekiline ulaşamadığı için Meclis grubu düştü ve grup başkanvekilliği görevin sona erdi. Milletvekilliğin sürüyor.', pk, esik), t);
        n := n + 1;
      end loop;
      delete from oyun.grup_dusme where parti_id = r.pid;
      perform oyun.olay('meclis', format('%s, milletvekili sayısı %s sınırının altında kaldığı için Meclis grubunu kaybetti; grup başkanvekillikleri sona erdi.', pk, esik), null, r.pid, t);
    end if;
  end loop;
  return n;
exception when others then perform oyun.tick_hata_yaz('grup_dusme_tick', sqlerrm, null); return 0;
end $f$;

-- ===== 2) Kapatma oylaması: 7 gündür girmeyen ve oy vermeyen ortak sayılmaz =====
create or replace function oyun.tasfiye_gerekli(p_kurul bigint) returns numeric language sql stable set search_path = '' as $f$
  select round(0.75 * (100 - coalesce(sum(o.pay), 0)), 2)
    from oyun.genel_kurul k join oyun.sirket_ortaklari o on o.sirket_id = k.sirket_id join oyun.profiller p on p.id = o.user_id
   where k.id = p_kurul and (oyun.pasif_mi(p.son_gorulme, oyun.simdi()) or (p.yasakli and p.engel_bitis is null))
     and not exists (select 1 from oyun.genel_kurul_oy v where v.kurul_id = k.id and v.user_id = o.user_id)
$f$;

-- ===== 3) Davayı geri çekme =====
create or replace function public.adliye_dava_geri_cek(p_dava bigint) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); d oyun.adliye_davalar; t timestamptz := oyun.simdi();
begin
  if p.id is null then raise exception 'Oturum açmalısın.'; end if;
  select * into d from oyun.adliye_davalar where id = p_dava for update;
  if d.id is null then raise exception 'Dava bulunamadı.'; end if;
  if d.davaci is distinct from p.id then raise exception 'Davayı yalnız açan kişi geri çekebilir.'; end if;
  if d.davaci_bakanlik is not null and oyun.bm_yetki(p.id, d.davaci_bakanlik) is null then raise exception 'Bakanlık adına açılan davayı yalnız görevdeki bakan geri çekebilir.'; end if;
  if d.durum <> 'acik' then raise exception 'Bu davada karar çıktı; artık geri çekilemez.'; end if;
  update oyun.adliye_davalar set durum = 'karar', karar = 'dusme', ilk_karar = 'dusme', karar_at = t, kesin = false, karar_uzatildi = false,
         harc_durum = case when harc > 0 then 'hazine' end, gerekce = 'Davacı davasından vazgeçti. Dava düştü; yatırılan harç geri verilmedi.' where id = d.id;
  update oyun.baro_adli_yardim set durum = 'iptal', karar_gerekce = 'Davacı davayı geri çekti', karar_at = now() where dava_id = d.id and durum = 'bekliyor';
  perform oyun.adliye_kesinlestir(d.id, t);
  update oyun.adliye_davalar set harc_durum = 'hazine' where id = d.id and harc > 0; -- kesinleştirme düşen davada "iade" yazar; vazgeçmede iade yok
  if d.davali is not null then perform oyun.bildir(d.davali, format('Adliye #%s: %s sana açtığı davayı geri çekti. Dava düştü.', d.id, oyun.kad(p.id)), t); end if;
  if d.davali_parti is not null then
    perform oyun.bildir(pa.gb, format('Adliye #%s: %s partine açtığı davayı geri çekti. Dava düştü.', d.id, oyun.kad(p.id)), t) from oyun.partiler pa where pa.id = d.davali_parti and pa.gb is not null;
  end if;
  perform oyun.olay('adliye', format('Adliye #%s: davacı davasını geri çekti, dava düştü.', d.id), null, null, t);
  return jsonb_build_object('tamam', true);
end $f$;

-- ===== 4) Cumhurbaşkanı adayı desteği anketi =====
alter table oyun.ajans_is add column if not exists aday uuid references oyun.profiller(id) on delete set null;
alter table oyun.ajans_cevap add column if not exists secim text;
create or replace function public.ajans_aday_anketi(p_sirket bigint, p_il integer, p_kaynak text, p_aday text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); h oyun.profiller; j jsonb;
begin
  if p.id is null then raise exception 'Oturum açmalısın.'; end if;
  if nullif(btrim(coalesce(p_aday, '')), '') is null then h := p;
  else
    select * into h from oyun.profiller where lower(kad) = lower(btrim(p_aday)) and not coalesce(yasakli, false);
    if h.id is null then raise exception 'Bu kullanıcı adında oyuncu bulunamadı.'; end if;
    if h.id <> p.id and not exists (select 1 from oyun.partiler where gb = p.id and not kapali and id = h.parti_id) then
      raise exception 'Yalnız kendi adını sorabilirsin. Genel başkan kendi partisinin üyelerini de sorabilir.'; end if;
  end if;
  j := public.ajans_siparis(p_sirket, 'anket', p_il, p_kaynak, null);
  update oyun.ajans_is set aday = h.id where id = (j->>'id')::bigint;
  return oyun.ajans_is_json((select x from oyun.ajans_is x where x.id = (j->>'id')::bigint), p.id);
end $f$;
create or replace function public.ajans_aday_cevap(p_is bigint, p_cevap text) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); j jsonb;
begin
  if p_cevap is not null and p_cevap not in ('evet', 'hayir') then raise exception 'Geçersiz cevap.'; end if;
  if not exists (select 1 from oyun.ajans_is where id = p_is and aday is not null) then raise exception 'Anket bulunamadı.'; end if;
  if exists (select 1 from oyun.ajans_is where id = p_is and aday = p.id) then raise exception 'Kendi adının sorulduğu ankete katılamazsın.'; end if;
  perform set_config('oyun.aday_anket', '1', true);
  j := public.ajans_anket_cevap(p_is, null);
  perform set_config('oyun.aday_anket', '', true);
  update oyun.ajans_cevap set secim = p_cevap where is_id = p_is and user_id = p.id;
  return j;
end $f$;
revoke all on function public.adliye_dava_geri_cek(bigint), public.ajans_aday_anketi(bigint, integer, text, text), public.ajans_aday_cevap(bigint, text) from public, anon;
grant execute on function public.adliye_dava_geri_cek(bigint), public.ajans_aday_anketi(bigint, integer, text, text), public.ajans_aday_cevap(bigint, text) to authenticated, service_role;
revoke all on function oyun.grup_dusme_tick(timestamptz), oyun.tasfiye_gerekli(bigint) from public, anon, authenticated;

do $y$
declare
  yama jsonb := jsonb_build_array(
    jsonb_build_array('oyun.meclis_grup_guncelle(timestamptz)', '  dolu := oyun.dolu_sandalye();
  for g in select * from oyun.gruplar_canli() loop', '  dolu := oyun.dolu_sandalye();
  perform oyun.grup_dusme_tick(t); /*GRUP_DUSME*/
  for g in select * from oyun.gruplar_canli() loop'),
    jsonb_build_array('oyun.meclis_grup_guncelle(timestamptz)', 'Görevdeki kimse otomatik görevden alınmaz. */', 'Koltuk sayısı azaldı diye görevdeki kimse alınmaz; parti 20 vekilin altında 3 gün kalırsa grup düşer (grup_dusme_tick, 26.12.2026). */'),
    jsonb_build_array('oyun.genel_kurul_kapat(bigint,boolean)', '    karar := case when k.katilim >= 25 and k.evet > k.hayir and (k.tur <> ''tasfiye'' or k.evet >= 75 * k.katilim / 100) then ''kabul'' else ''ret'' end;',
      '    if k.tur = ''tasfiye'' then /*GIRMEYEN_ORTAK*/
      -- Payların %75''i evet demeli; 7 gündür oyuna girmeyen ve oy vermeyen ortağın payı hesaba katılmaz (tasfiye payı yine ödenir).
      karar := case when k.katilim >= 25 and k.evet > k.hayir and k.evet >= oyun.tasfiye_gerekli(k.id) then ''kabul'' else ''ret'' end;
      if karar = ''ret'' then k.sonuc := format(''Yeterli evet çıkmadı: evet %%%s, gereken en az %%%s.'', replace(round(k.evet, 1)::text, ''.'', '',''), replace(round(greatest(25, oyun.tasfiye_gerekli(k.id)), 1)::text, ''.'', '','')); end if;
    else
      karar := case when k.katilim >= 25 and k.evet > k.hayir then ''kabul'' else ''ret'' end;
    end if;'),
    jsonb_build_array('public.sirket_kapat_onizle(bigint)', 'Payların %%75''''i "evet" derse şirket kapanır.'', benim)',
      'Payların %%75''''i "evet" derse şirket kapanır. 7 gündür girmeyen ortaklar 24 saatin sonunda bu hesaba katılmaz, payları yine ödenir.'', benim)'),
    jsonb_build_array('public.ajans_anket_cevap(bigint,bigint)', '  if k.il_id is not null and k.il_id <> p.il_id then', '  if k.aday is not null and coalesce(current_setting(''oyun.aday_anket'', true), '''') <> ''1'' then raise exception ''Bu anket için uygulamadan çıkıp yeniden girmelisin.''; end if;
  if k.il_id is not null and k.il_id <> p.il_id then'),
    jsonb_build_array('oyun.ajans_is_json(oyun.ajans_is,uuid)', '''yayimlandi'', j.yayimlandi,', '''aday'', case when j.aday is not null then oyun.gorunen_ad(j.aday) end, ''yayimlandi'', j.yayimlandi,'),
    jsonb_build_array('oyun.ajans_tick()', '      -- kullanılmayan ödül havuzu ajansın gelirinde kalır', '      if k.aday is not null then /*ADAY_ANKETI*/
        select v_sonuc || jsonb_build_object(''partiler'', ''[]''::jsonb, ''aday'', oyun.gorunen_ad(k.aday), ''evet'', count(*) filter (where c.secim = ''evet''), ''hayir'', count(*) filter (where c.secim = ''hayir''),
                 ''kararsiz'', count(*) filter (where c.secim is null), ''kararsiz_yuzde'', case when count(*) > 0 then round(count(*) filter (where c.secim is null) * 100.0 / count(*), 1) else 0 end,
                 ''evet_yuzde'', coalesce(round(count(*) filter (where c.secim = ''evet'') * 100.0 / nullif(count(*) filter (where c.secim is not null), 0), 1), 0),
                 ''hayir_yuzde'', coalesce(round(count(*) filter (where c.secim = ''hayir'') * 100.0 / nullif(count(*) filter (where c.secim is not null), 0), 1), 0))
          into v_sonuc from oyun.ajans_cevap c where c.is_id = k.id;
      end if;
      -- kullanılmayan ödül havuzu ajansın gelirinde kalır.'),
    jsonb_build_array('public.ajans_anket_yayimla(bigint)', '  perform oyun.olay(''anket'', format(''%s anketi (%s, %s kişi', '  if k.aday is not null then
    perform oyun.olay(''anket'', format(''%s araştırması (%s, %s kişi, hata payı ±%s): "Cumhurbaşkanlığı seçiminde %s aday olsa oy verir misin?" Evet %%%s, Hayır %%%s. Kararsız %%%s.'',
      (select ad from oyun.sirketler where id = k.sirket_id), coalesce((select ad from oyun.iller where id = k.il_id), ''Türkiye''), k.sonuc->>''n'', replace(k.sonuc->>''hata'', ''.'', '',''),
      k.sonuc->>''aday'', replace(k.sonuc->>''evet_yuzde'', ''.'', '',''), replace(k.sonuc->>''hayir_yuzde'', ''.'', '',''), replace(k.sonuc->>''kararsiz_yuzde'', ''.'', '','')), k.il_id, k.parti_id, t);
    return oyun.ajans_is_json((select j from oyun.ajans_is j where id = k.id), p.id);
  end if;
  perform oyun.olay(''anket'', format(''%s anketi (%s, %s kişi'),
    jsonb_build_array('public.ajans_gundem()', '    ''anket'', case when k.id is not null then', '    -- eski uygulama yanlış soru göstermesin diye aday anketi ayrı alanda gider
    ''aday_anket'', case when k.id is not null and k.aday is not null then jsonb_build_object(''id'', k.id, ''ajans'', (select ad from oyun.sirketler where id = k.sirket_id),
        ''hedef'', coalesce((select ad from oyun.iller where id = k.il_id), ''Türkiye''), ''odul'', case when k.havuz >= k.odul then k.odul else 0 end, ''bit'', k.bit,
        ''aday'', oyun.gorunen_ad(k.aday), ''kad'', oyun.kad(k.aday), ''parti'', (select pp.kisa from oyun.partiler pp join oyun.profiller pr on pr.parti_id = pp.id where pr.id = k.aday)) end,
    ''anket'', case when k.id is not null and k.aday is null then'),
    jsonb_build_array('public.ajans_gundem()', 'and veren <> p.id
    and not exists', 'and veren <> p.id and aday is distinct from p.id
    and not exists'));
  y jsonb; d text; eski text;
begin
  for y in select * from jsonb_array_elements(yama) loop
    d := pg_get_functiondef((y->>0)::regprocedure);
    if position(y->>2 in d) > 0 then continue; end if;
    eski := y->>1;
    if (length(d) - length(replace(d, eski, ''))) / length(eski) <> 1 then raise exception 'yama yeri bulunamadı: % · %', y->>0, left(eski, 90); end if;
    execute replace(d, eski, y->>2);
  end loop;
end $y$;
