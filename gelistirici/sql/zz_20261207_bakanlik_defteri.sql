-- 07.12.2026 · 2026.12.07-3 · BAKANLIK HESAP DEFTERİ: GERÇEK ₺ TUTARI + HER KALEM ADIYLA
-- Yalnız kayıt/gösterim: kasalardan çıkan para, icraat ve ihale bedelleri, karne hesabı değişmez.
-- 1) Oyuncuya ₺ ile ödenen kalemler (avukat maaşı/ücreti, dava gideri) defterde "0,04 milyar" görünüyordu. Gerçek ₺ tutarı `tl` sütununda.
-- 2) "Kasadan çıkış", "İcraat bedeli", "Kamu ihalesi bütçesi", "Kasaya giriş" yerine programın/icraatın/ihalenin adı ve ili yazılır.
-- 3) Eski kayıtların açıklaması kendi kaynak tablolarından düzeltilir (tutar ve bakiye aynen kalır).
-- Yamalar işaretlidir (/* BK_DEFTER */); tekrar çalıştırmak güvenlidir.

alter table oyun.bakanlik_hareket add column if not exists tl numeric;
comment on column oyun.bakanlik_hareket.tl is 'Oyuncuya/mahkemeye ₺ ile ödenen kalemlerde gerçek ₺ tutarı (işaretli). Diğer kalemlerde boş.';

-- Mağazadaki uygulamanın tanımadığı türler adıyla gider (uygulama bilmediği türü olduğu gibi yazar).
create or replace function oyun.bk_tur_ad(p_tur text) returns text
language sql immutable set search_path to '' as $f$
  select case p_tur when 'program' then 'Resmî programlar' when 'emir' then 'İl güvenlik emirleri' when 'hukuk' then 'Avukat giderleri'
    when 'yonetim' then 'Oyun yönetimi' else p_tur end
$f$;
create or replace function oyun.bk_ihale_ad(p_proje text, p_il integer) returns text
language sql stable set search_path to '' as $f$
  select coalesce((select p.ad from oyun.kamu_ihale_proje p where p.kod = p_proje), 'Kamu ihalesi') || coalesce((select ' (' || i.ad || ')' from oyun.iller i where i.id = p_il), '')
$f$;
revoke all on function oyun.bk_tur_ad(text), oyun.bk_ihale_ad(text, integer) from public, anon, authenticated;

do $y$
begin
  perform oyun.fn_yama('oyun.tg_bakanlik_kasa_hareket()'::regprocedure, '/* BK_DEFTER */', array[
    'insert into oyun.bakanlik_hareket(kod, zaman, tutar, bakiye, tur, aciklama, user_id)',
    'insert into oyun.bakanlik_hareket(kod, zaman, tutar, bakiye, tur, aciklama, user_id, tl) /* BK_DEFTER */',
    'left(ac, 200), auth.uid());',
    'left(ac, 200), auth.uid(), case when tur in (''hukuk'', ''dava'') then round(d * oyun.bakanlik_tl_birim()) end);']);
  perform oyun.fn_yama('public.resmi_program_yap(text,integer,text,text)'::regprocedure, '/* BK_DEFTER */', array[
    'update oyun.bakanlik_kasa set kasa = kasa - mal where kod = r.bakanlik;',
    'perform oyun.bm_neden(''program'', k.ad || coalesce('' ('' || ilad || '')'', '''')); /* BK_DEFTER */
    update oyun.bakanlik_kasa set kasa = kasa - mal where kod = r.bakanlik;
    perform oyun.bm_neden(null, null);']);
  perform oyun.fn_yama('public.icraat_yap(text,integer)'::regprocedure, '/* BK_DEFTER */', array[
    'update oyun.bakanlik_kasa set kasa = kasa - i.maliyet where kod = i.bakanlik;',
    'perform oyun.bm_neden(''icraat'', ''İcraat: '' || i.ad || coalesce('' ('' || ilad || '')'', '''')); /* BK_DEFTER */
  update oyun.bakanlik_kasa set kasa = kasa - i.maliyet where kod = i.bakanlik;
  perform oyun.bm_neden(null, null);']);
  perform oyun.fn_yama('public.ihale_ac(text,integer,integer)'::regprocedure, '/* BK_DEFTER */', array[
    'update oyun.bakanlik_kasa set kasa = kasa - butce where kod = pr.bakanlik and kasa >= butce;
    if not found then raise exception ''Bakanlık kasasında % milyar ₺ gerekli.'', replace(butce::text, ''.'', '',''); end if;',
    'perform oyun.bm_neden(''ihale'', ''İhale: '' || oyun.bk_ihale_ad(pr.kod, v_il)); /* BK_DEFTER */
    update oyun.bakanlik_kasa set kasa = kasa - butce where kod = pr.bakanlik and kasa >= butce;
    if not found then raise exception ''Bakanlık kasasında % milyar ₺ gerekli.'', replace(butce::text, ''.'', '',''); end if;
    perform oyun.bm_neden(null, null);']);
  perform oyun.fn_yama('oyun.ihale_iade(oyun.kamu_ihale,numeric)'::regprocedure, '/* BK_DEFTER */', array[
    'else update oyun.bakanlik_kasa set kasa = kasa + p_milyar where kod = x.bakanlik; end if;',
    'else
    perform oyun.bm_neden(''ihale'', ''İhaleden artan ödenek: '' || oyun.bk_ihale_ad(x.proje, x.il_id)); /* BK_DEFTER */
    update oyun.bakanlik_kasa set kasa = kasa + p_milyar where kod = x.bakanlik;
    perform oyun.bm_neden(null, null);
  end if;']);
  perform oyun.fn_yama('public.sektor_politika_ayarla(text,text)'::regprocedure, '/* BK_DEFTER */', array[
    'update oyun.bakanlik_kasa set kasa = kasa - a.tesvik_bedel where kod = y.bakanlik and kasa >= a.tesvik_bedel;
    if not found then raise exception ''Teşvik için bakanlık kasasında % milyar ₺ gerekli.'', a.tesvik_bedel; end if;',
    'perform oyun.bm_neden(''tesvik'', ''Sektör teşviki: '' || y.ad); /* BK_DEFTER */
    update oyun.bakanlik_kasa set kasa = kasa - a.tesvik_bedel where kod = y.bakanlik and kasa >= a.tesvik_bedel;
    if not found then raise exception ''Teşvik için bakanlık kasasında % milyar ₺ gerekli.'', a.tesvik_bedel; end if;
    perform oyun.bm_neden(null, null);']);
  perform oyun.fn_yama('public.rekabet_ac(integer,text)'::regprocedure, '/* BK_DEFTER */', array[
    'update oyun.bakanlik_kasa set kasa = kasa - 0.5 where kod = ''ticaret'' and kasa >= 0.5;
  if not found then raise exception ''Ticaret Bakanlığı kasasında 0,5 milyar ₺ gerekli.''; end if;',
    'perform oyun.bm_neden(''denetim'', format(''Rekabet soruşturması: %s (%s)'', sad, ilad)); /* BK_DEFTER */
  update oyun.bakanlik_kasa set kasa = kasa - 0.5 where kod = ''ticaret'' and kasa >= 0.5;
  if not found then raise exception ''Ticaret Bakanlığı kasasında 0,5 milyar ₺ gerekli.''; end if;
  perform oyun.bm_neden(null, null);']);
  perform oyun.fn_yama('public.spk_inceleme_ac(bigint,text,text)'::regprocedure, '/* BK_DEFTER */', array[
    'update oyun.bakanlik_kasa set kasa=kasa-0.5 where kod=''maliye'' and kasa>=0.5;
  if not found then raise exception ''Maliye Bakanlığı kasasında 0,5 milyar ₺ gerekli.''; end if;',
    'perform oyun.bm_neden(''denetim'', ''SPK incelemesi: '' || s.ad); /* BK_DEFTER */
  update oyun.bakanlik_kasa set kasa=kasa-0.5 where kod=''maliye'' and kasa>=0.5;
  if not found then raise exception ''Maliye Bakanlığı kasasında 0,5 milyar ₺ gerekli.''; end if;
  perform oyun.bm_neden(null, null);']);
  perform oyun.fn_yama('public.bakanlik_dava_ac(text,text,text,text,text)'::regprocedure, '/* BK_DEFTER */', array[
    'update oyun.bakanlik_kasa k set kasa = k.kasa - v_harc / birim where k.kod = b.kod;',
    'perform oyun.bm_neden(''dava'', ''Dava harcı · davalı '' || oyun.kad(h.id)); /* BK_DEFTER */
    update oyun.bakanlik_kasa k set kasa = k.kasa - v_harc / birim where k.kod = b.kod;
    perform oyun.bm_neden(null, null);']);
  perform oyun.fn_yama((select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'adliye_istinaf'), '/* BK_DEFTER */', array[
    'update oyun.bakanlik_kasa k set kasa=k.kasa-v_gider/birim where k.kod=v_bak;',
    'perform oyun.bm_neden(''dava'', ''İstinaf harcı · Dava #'' || d.id); /* BK_DEFTER */
   update oyun.bakanlik_kasa k set kasa=k.kasa-v_gider/birim where k.kod=v_bak;
   perform oyun.bm_neden(null, null);']);
  perform oyun.fn_yama('oyun.istinaf_teminat_kapat(bigint,text,timestamptz)'::regprocedure, '/* BK_DEFTER */', array[
    'update oyun.bakanlik_kasa k set kasa = k.kasa + i.teminat / birim where k.kod = i.teminat_bakanlik;',
    'perform oyun.bm_neden(''dava'', ''İstinaf harcı iadesi · Dava #'' || p_dava); /* BK_DEFTER */
      update oyun.bakanlik_kasa k set kasa = k.kasa + i.teminat / birim where k.kod = i.teminat_bakanlik;
      perform oyun.bm_neden(null, null);']);
  perform oyun.fn_yama('public.bakanlik_masasi(text)'::regprocedure, '/* BK_DEFTER */', array[
    'jsonb_build_object(''tur'', g.tur, ''giris'', g.giris, ''cikis'', g.cikis)',
    'jsonb_build_object(''tur'', oyun.bk_tur_ad(g.tur), ''giris'', g.giris, ''cikis'', g.cikis, ''tl'', g.tl) /* BK_DEFTER */',
    'round(coalesce(-sum(x.tutar) filter (where x.tutar < 0), 0), 2) cikis
',
    'round(coalesce(-sum(x.tutar) filter (where x.tutar < 0), 0), 2) cikis, case when bool_and(x.tl is not null) then sum(x.tl) end tl
',
    '''tur'', x.tur, ''aciklama'', x.aciklama, ''kim''',
    '''tur'', x.tur, ''aciklama'', x.aciklama || case when x.tl is not null then '' · '' || oyun.tl(abs(x.tl)) || '' ₺'' else '''' end, ''aciklama_sade'', x.aciklama, ''tl'', x.tl, ''kim''',
    '''tavan'', a.tavan,',
    '''tavan'', a.tavan, ''tl_birim'', round(oyun.bakanlik_tl_birim()),']);
  perform oyun.fn_yama((select p.oid::regprocedure from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'public' and p.proname = 'butce_raporu'), '/* BK_DEFTER */', array[
    '''bakanlik_harcama'', coalesce((select jsonb_agg(jsonb_build_object(''tur'', x.tur,',
    '''bakanlik_harcama'', coalesce((select jsonb_agg(jsonb_build_object(''tur'', oyun.bk_tur_ad(x.tur), /* BK_DEFTER */']);
end $y$;

-- Eski kayıtlar: açıklama ve tür kaynağından; tutar/bakiye değişmez
update oyun.bakanlik_hareket h set tur = 'program', aciklama = left(k.ad || coalesce(' (' || i.ad || ')', ''), 200)
  from oyun.resmi_program r join oyun.resmi_program_tur k on k.kod = r.kod left join oyun.iller i on i.id = r.il_id
 where h.aciklama = 'Kasadan çıkış' and h.tur = 'gider' and r.zaman = h.zaman and r.user_id = h.user_id and r.bakanlik = h.kod;
update oyun.bakanlik_hareket h set aciklama = left('İcraat: ' || c.ad || coalesce(' (' || i.ad || ')', ''), 200)
  from oyun.icraat_kayit r join oyun.icraatlar c on c.kod = r.kod left join oyun.iller i on i.id = r.il_id
 where h.aciklama = 'İcraat bedeli' and r.zaman = h.zaman and r.bakan = h.user_id and c.bakanlik = h.kod;
update oyun.bakanlik_hareket h set aciklama = 'İhale: ' || oyun.bk_ihale_ad(k.proje, k.il_id)
  from oyun.kamu_ihale k where h.aciklama = 'Kamu ihalesi bütçesi' and k.bas = h.zaman and k.bakanlik = h.kod;
update oyun.bakanlik_hareket h set tur = 'ihale', aciklama = 'İhaleden artan ödenek: ' || oyun.bk_ihale_ad(k.proje, k.il_id)
  from oyun.kamu_ihale k
 where h.aciklama in ('Kamu ihalesi iadesi', 'Kasaya giriş') and h.tutar > 0 and k.bakanlik = h.kod
   and ((k.durum = 'iptal' and abs(h.tutar - k.butce) < 0.001 and h.zaman between k.bas and k.bit)
     or (k.bedel is not null and h.tutar < k.butce and h.zaman between k.bit and k.bit + interval '15 minutes'));
update oyun.bakanlik_hareket h set aciklama = 'Sektör teşviki: ' || y.ad
  from oyun.sektor_politika s join oyun.sektor_yetki y on y.sektor = s.sektor
 where h.aciklama = 'Sektör teşvik ödemesi' and s.son_degisim = h.zaman and y.bakanlik = h.kod;
update oyun.bakanlik_hareket h set tl = -d.harc, aciklama = left('Dava harcı · davalı ' || oyun.kad(d.davali), 200)
  from oyun.adliye_davalar d where h.aciklama = 'Dava, tazminat ya da icra' and h.tl is null and d.acilis = h.zaman and d.davaci_bakanlik = h.kod;
update oyun.bakanlik_hareket set tur = 'emir' where tur = 'gider' and aciklama like 'İl güvenlik ve uzlaşma emri%';
update oyun.bakanlik_hareket h set tl = -o.tutar
  from oyun.bakanlik_avukat_odeme o join oyun.bakanlik_avukat b on b.id = o.kadro_id
 where h.tur = 'hukuk' and h.tl is null and o.odendi and b.bakanlik = h.kod and h.aciklama like 'Kadrolu avukat maaşı%' || oyun.kad(b.avukat_id)
   and (h.zaman at time zone 'Europe/Istanbul')::date = o.gun;
update oyun.bakanlik_hareket h set tl = -v.ucret
  from oyun.avukat_vekaletleri v
 where h.tur = 'hukuk' and h.tl is null and h.aciklama = format('Dava #%s avukatlık ücreti', v.dava_id) and abs(extract(epoch from v.tarih - h.zaman)) < 5;
