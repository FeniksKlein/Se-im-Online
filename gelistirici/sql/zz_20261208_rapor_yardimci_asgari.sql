-- =====================================================================
--  08.12.2026  BETA RAPORU: AÇIK KAPATMA, YARDIMCI KADROSU, ASGARİ ÜCRET TESPİT KOMİSYONU
--  A) Açık kapatma: belediye seçimi kilidi (kredi/imar barışı/arsa satışı 4 gün önce, ihale seçim günü); adaylara sandıktan
--     12 saat önce gözaltı yok; servet vergisi ve adli yardım matrahına altın/döviz/borsa; kurultay imza paydası yalnız imza
--     atabilecek üyeler; serbest metinli kanun "tavsiye niteliğinde"; tasfiyede ortak cari borcu paydan düşer; MASAK yüksek maaş.
--  B) Bakan, belediye başkanı ve vali birer yardımcı seçer (makam ajandası; kabul/istifa/görevden alma, maaş, CİMER yanıtı).
--  C) Asgari ücreti devlet-işçi-işveren komisyonu belirler (her ayın 25-27'si; olağanüstü 48 saat). Meclis/tek kişi belirlemez.
--  Canlı: beta_rapor_20261208_a, b1, b2, c, d, e, f (denemeler canlıda geri alınan işlemle yapıldı).
-- =====================================================================

-- ---------- A) AÇIK KAPATMA ----------
create or replace function oyun.bel_secim_kilidi(p_ihale boolean default false)
 returns text language sql stable set search_path to ''
as $function$
  select (select format('Belediye seçimi süreci başladığı için bu işlem kapalı. Yeni başkan göreve başlayınca (%s) açılır.',
                        to_char(coalesce(s.goreve_bas, s.sonuc_at + interval '1 day') at time zone 'Europe/Istanbul', 'DD.MM HH24:MI'))
            from oyun.secimler s
           where s.tur = 'bel' and not s.ara
             and oyun.simdi() >= s.oy_bas - case when p_ihale then interval '0' else interval '4 days' end
             and oyun.simdi() < coalesce(s.goreve_bas, s.sonuc_at + interval '1 day')
           order by s.oy_bas limit 1)
$function$;

create or replace function oyun.aday_gozalti_engel(h uuid)
 returns text language sql stable set search_path to ''
as $function$
  select case when exists (
    select 1 from oyun.adaylar a join oyun.secimler s on s.id = a.secim_id
      left join oyun.secimler mv on s.tur = 'mv_on' and mv.tur = 'mv' and mv.donem = s.donem
     where a.user_id = h
       and ((s.tur in ('mv','mv_ara','cb','cb2','bel') and s.durum = 'bekliyor' and oyun.simdi() between s.oy_bas - interval '12 hours' and s.oy_bit)
         or (mv.id is not null and mv.durum = 'bekliyor' and oyun.simdi() between mv.oy_bas - interval '12 hours' and mv.oy_bit)))
    then 'Bu oyuncu seçimde aday: sandıktan 12 saat önce ve oy verme süresince adaylar gözaltına alınamaz (seçim güvenliği).' end
$function$;

do $yama$
declare d text; y text;
begin
  d := pg_get_functiondef('public.belediye_kredi_al(numeric,integer)'::regprocedure);
  if position('BEL_KILIT' in d) = 0 then
    y := replace(d, E'begin\n  if p_gun is null', E'begin\n  if oyun.bel_secim_kilidi() is not null then raise exception ''%'', oyun.bel_secim_kilidi(); end if; /*BEL_KILIT*/\n  if p_gun is null');
    if y = d then raise exception 'belediye_kredi_al yaması tutmadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('public.belediye_yatirim(text)'::regprocedure);
  if position('BEL_KILIT' in d) = 0 then
    y := replace(d, $a$raise exception 'Yatırım bulunamadı.'; end if;$a$, $a$raise exception 'Yatırım bulunamadı.'; end if;
  if y.kod in ('imar_barisi','arsa_satisi') and oyun.bel_secim_kilidi() is not null then raise exception '%', oyun.bel_secim_kilidi(); end if; /*BEL_KILIT*/$a$);
    if y = d then raise exception 'belediye_yatirim yaması tutmadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('public.ihale_ac(text,integer,integer)'::regprocedure);
  if position('BEL_KILIT' in d) = 0 then
    y := replace(d, $a$raise exception 'Belediye ihalesini yalnız belediye başkanı açar.'; end if;$a$, $a$raise exception 'Belediye ihalesini yalnız belediye başkanı açar.'; end if;
    if oyun.bel_secim_kilidi(true) is not null then raise exception '%', oyun.bel_secim_kilidi(true); end if; /*BEL_KILIT*/$a$);
    if y = d then raise exception 'ihale_ac yaması tutmadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('public.belediye_is_ihale_ac(text,text,text,numeric,integer)'::regprocedure);
  if position('BEL_KILIT' in d) = 0 then
    y := replace(d, 'PERFORM oyun.profilim();', 'PERFORM oyun.profilim();
    IF oyun.bel_secim_kilidi(true) IS NOT NULL THEN RAISE EXCEPTION ''%'', oyun.bel_secim_kilidi(true); END IF; /*BEL_KILIT*/');
    if y = d then raise exception 'belediye_is_ihale_ac yaması tutmadı'; end if; execute y;
  end if;

  d := pg_get_functiondef('oyun.gozalti_hedef_engel(uuid)'::regprocedure);
  if position('aday_gozalti_engel' in d) = 0 then
    y := replace(d, ' select case' || E'\n' || '   when o.n>=o.lim', ' select case' || E'\n' || '   when oyun.aday_gozalti_engel(h) is not null then oyun.aday_gozalti_engel(h)' || E'\n' || '   when o.n>=o.lim');
    if y = d then raise exception 'gozalti_hedef_engel yaması tutmadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('oyun.mv_gozalti_giris_koruma()'::regprocedure);
  if position('aday_gozalti_engel' in d) = 0 then
    y := replace(d, E' end if;\n return new;\nend', E' end if;\n if tg_table_name=''icisleri_tedbir_v2'' and oyun.aday_gozalti_engel(h) is not null and (tg_op=''INSERT'' or old.durum is distinct from new.durum) then raise exception ''%'', oyun.aday_gozalti_engel(h); end if;\n return new;\nend');
    if y = d then raise exception 'mv_gozalti_giris_koruma yaması tutmadı'; end if; execute y;
  end if;

  d := pg_get_functiondef('oyun.net_servet_kisi(uuid)'::regprocedure);
  if position('piyasa_pozisyon' in d) = 0 then
    y := replace(d, 'where m.user_id = p.id and not m.kapandi), 0) nakit,', 'where m.user_id = p.id and not m.kapandi), 0)
      + coalesce((select sum(x.miktar * k.fiyat) from oyun.meslek_portfoy x join oyun.meslek_kur k on k.kod = x.kod where x.user_id = p.id), 0)
      + coalesce((select sum(x.miktar * k.fiyat) from oyun.piyasa_pozisyon x join oyun.piyasa_varlik k on k.kod = x.kod where x.user_id = p.id), 0) nakit,');
    if y = d then raise exception 'net_servet_kisi yaması tutmadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('oyun.net_servet_tablo()'::regprocedure);
  if position('piyasa_pozisyon' in d) = 0 then
    y := replace(d, 'where m.user_id = p.id and not m.kapandi), 0) nakit,', 'where m.user_id = p.id and not m.kapandi), 0)
    + coalesce((select sum(x.miktar * k.fiyat) from oyun.meslek_portfoy x join oyun.meslek_kur k on k.kod = x.kod where x.user_id = p.id), 0)
    + coalesce((select sum(x.miktar * k.fiyat) from oyun.piyasa_pozisyon x join oyun.piyasa_varlik k on k.kod = x.kod where x.user_id = p.id), 0) nakit,');
    if y = d then raise exception 'net_servet_tablo yaması tutmadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('oyun.adli_yardim_varlik(uuid)'::regprocedure);
  if position('piyasa_pozisyon' in d) = 0 then
    y := replace(d, 'where m.user_id = u and not m.kapandi), 0)', 'where m.user_id = u and not m.kapandi), 0)
      + coalesce((select sum(x.miktar * k.fiyat) from oyun.meslek_portfoy x join oyun.meslek_kur k on k.kod = x.kod where x.user_id = u), 0)
      + coalesce((select sum(x.miktar * k.fiyat) from oyun.piyasa_pozisyon x join oyun.piyasa_varlik k on k.kod = x.kod where x.user_id = u), 0)
      + coalesce((select sum(greatest(s.kasa, 0) * o.pay / 100) from oyun.sirket_ortaklari o join oyun.sirketler s on s.id = o.sirket_id and s.aktif where o.user_id = u), 0)');
    if y = d then raise exception 'adli_yardim_varlik yaması tutmadı'; end if; execute y;
  end if;

  d := pg_get_functiondef('oyun.kanun_yururluk(bigint,timestamptz,text)'::regprocedure);
  if position('TAVSIYE' in d) = 0 then
    y := replace(d, E'    format(''%s sayılı %s'',v_no,k.baslik),\n', E'    format(''%s sayılı %s'',v_no,k.baslik) || case when tavsiye then '' (tavsiye niteliğinde)'' else '''' end,\n');
    if y = d then raise exception 'kanun_yururluk yaması 1 tutmadı'; end if; d := y;
    y := replace(d, E'end,'''') || k.metin,k.id,t);', E'end,'''') || case when tavsiye then ''[Tavsiye niteliğinde kanun: Meclis''''in beyanıdır, oyun kurallarını değiştirmez ve moderatörlerce uygulanmaz.] '' else '''' end || k.metin,k.id,t); /*TAVSIYE*/');
    if y = d then raise exception 'kanun_yururluk yaması 2 tutmadı'; end if; d := y;
    y := replace(d, '  uygulama jsonb; oran numeric; eski numeric;', '  uygulama jsonb; oran numeric; eski numeric; tavsiye boolean;');
    if y = d then raise exception 'kanun_yururluk yaması 3 tutmadı'; end if; d := y;
    y := replace(d, '  v_no:=nextval(''oyun.kanun_no'');', '  tavsiye := k.tur=''serbest'' and coalesce(k.veri,''{}''::jsonb)=''{}''::jsonb;
  if tavsiye then p_not := btrim(coalesce(p_not,'''') || '' Tavsiye niteliğindedir; oyun kurallarını değiştirmez.''); end if;
  v_no:=nextval(''oyun.kanun_no'');');
    if y = d then raise exception 'kanun_yururluk yaması 4 tutmadı'; end if;
    execute y;
  end if;

  d := pg_get_functiondef('oyun.genel_kurul_kapat(bigint,boolean)'::regprocedure);
  if position('CARI_MAHSUP' in d) = 0 then
    y := replace(d, $a$      for x in select * from oyun.sirket_ortaklari where sirket_id = s.id loop
        if v_havuz * x.pay / 100 > 0 then
          perform oyun.para_islem(x.user_id, round(v_havuz * x.pay / 100, 2), 'sirket',$a$,
$a$      /*CARI_MAHSUP*/ for x in with o as (select so.user_id, so.pay, coalesce(oc.borc, 0) borc from oyun.sirket_ortaklari so
                                 left join oyun.ortak_cari oc on oc.sirket_id = so.sirket_id and oc.user_id = so.user_id where so.sirket_id = s.id),
               h as (select o.*, greatest(0, (v_havuz + (select sum(borc) from o)) * o.pay / 100 - o.borc) hak from o)
               select h.*, case when (select sum(borc) from h) = 0 then v_havuz * h.pay / 100
                                when (select sum(hak) from h) > 0 then v_havuz * h.hak / (select sum(hak) from h) else 0 end odenecek from h loop
        if x.borc > 0 then
          update oyun.ortak_cari set borc = 0, guncelleme = t where sirket_id = s.id and user_id = x.user_id;
          insert into oyun.ortak_cari_hareket(sirket_id, user_id, zaman, tur, tutar, oran, borc_sonra) values (s.id, x.user_id, t, 'odeme', x.borc, 0, 0);
          perform oyun.bildir(x.user_id, format('%s tasfiye edildi: şirkete %s ₺ cari borcun tasfiye payından düşüldü.', s.ad, oyun.tl(x.borc)), t);
        end if;
        if x.odenecek > 0 then
          perform oyun.para_islem(x.user_id, round(x.odenecek, 2), 'sirket',$a$);
    if y = d then raise exception 'genel_kurul_kapat yaması tutmadı'; end if;
    execute y;
  end if;

  d := pg_get_functiondef('oyun.masak_tur_ad(text)'::regprocedure);
  if position('yuksek_maas' in d) = 0 then
    y := replace(d, $a$when 'elle' then$a$, $a$when 'yuksek_maas' then 'Maaş adıyla para aktarma'
                when 'elle' then$a$);
    if y = d then raise exception 'masak_tur_ad yaması tutmadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('oyun.masak_tarama_tick()'::regprocedure);
  if position('yuksek_maas' in d) = 0 then
    y := replace(d, $a$  return jsonb_build_object('yeni_dosya', n);$a$, $a$  -- 8) Piyasanın çok üstünde maaşla şirketten kişiye para aktarma (7 günde, işin değerini aşan kısım)
  for r in
    select im.sirket_id id, s.ad, im.user_id, oyun.sirket_sorumlu(im.sirket_id) patron, count(*) gun, sum(im.maas) maas, sum(im.katma) katma
      from oyun.istihdam_mesai im join oyun.sirketler s on s.id = im.sirket_id
     where im.zaman > t - interval '7 days' group by im.sirket_id, s.ad, im.user_id having sum(im.maas) - sum(im.katma) >= 50000 * e
  loop
    if r.patron is not null and not exists (select 1 from oyun.masak where tur = 'yuksek_maas' and user_id = r.user_id and zaman > t - interval '7 days') then
      perform oyun.masak_ekle('yuksek_maas', r.user_id, r.patron, null, r.maas - r.katma,
        format('%s, %s (şirket #%s, yöneten: %s) şirketinden son 7 günde %s mesai için %s ₺ maaş aldı; bu işin şirkete kattığı değer %s ₺. Aradaki %s ₺ maaş adıyla para aktarımı olabilir. İkisi arasında bağ ya da paranın geri dönüşü var mı bakın.',
               oyun.kad(r.user_id), r.ad, r.id, oyun.kad(r.patron), r.gun, oyun.tl(r.maas), oyun.tl(r.katma), oyun.tl(r.maas - r.katma)));
      n := n + 1;
    end if;
  end loop;

  return jsonb_build_object('yeni_dosya', n);$a$);
    if y = d then raise exception 'masak_tarama_tick yaması tutmadı'; end if; execute y;
  end if;
end $yama$;

alter table oyun.masak drop constraint if exists masak_tur_check;
alter table oyun.masak add constraint masak_tur_check check (tur = any (array['ani_servet','tekrarlayan_ticaret','parti_harcama','ihale_kayirma','kredi_sermaye','davet_suistimal','buyuk_havale','yeni_hesap_aktarim','para_toplama','sik_aktarim','takipte_aktarim','hesap_bosaltma','buyuk_devir','muzayede_asiri','elle','sirket_bosaltma','buyuk_kar_payi','cari_borc','devir_oncesi_bosaltma','besleme_hesap','hizli_zenginlesme','buyuk_sponsorluk','yuksek_maas']));

create or replace function oyun.pkd_aktif_uye(p_parti bigint, p_t timestamptz)
 returns integer language sql stable set search_path to ''
as $function$
  /* IMZA_PAYDA: yalnız imza atabilecek üyeler (3 günlük hesap; açık kampanya varsa kampanyadan önce üye olmuş) */
  select count(*)::int from oyun.profiller p
   where p.parti_id = p_parti and not coalesce(p.yasakli, false) and p.son_gorulme >= p_t - interval '3 days' and p.olusturma <= p_t - interval '3 days'
     and coalesce(p.parti_at, p.olusturma) <= coalesce((select c.bas from oyun.sos_parti_imza c where c.parti_id = p_parti and c.durum = 'acik' and c.bit > p_t order by c.id desc limit 1), p_t)
$function$;

update oyun.gazete g set baslik = g.baslik || ' (tavsiye niteliğinde)',
       metin = '[Tavsiye niteliğinde kanun: Meclis''in beyanıdır, oyun kurallarını değiştirmez ve moderatörlerce uygulanmaz.] ' || g.metin
  from oyun.kanunlar k where g.tur = 'kanun' and k.id = g.ref_id and k.tur = 'serbest' and k.durum = 'yururlukte' and coalesce(k.veri, '{}'::jsonb) = '{}'::jsonb and g.baslik not like '%(tavsiye niteliğinde)';

revoke all on function oyun.bel_secim_kilidi(boolean), oyun.aday_gozalti_engel(uuid) from public, anon, authenticated;

-- ---------- B1) YARDIMCI KADROSU: ALTYAPI ----------
create table if not exists oyun.makam_yardimci (
  id bigint generated always as identity primary key,
  tur text not null check (tur in ('bakan','bel','vali')),
  bakanlik text, il_id smallint references oyun.iller(id),
  amir uuid not null references oyun.profiller(id),
  user_id uuid not null references oyun.profiller(id),
  bas timestamptz not null, bitis timestamptz, bitis_neden text, son_maas date not null,
  check ((tur = 'bakan' and bakanlik is not null) or (tur <> 'bakan' and il_id is not null)));
create unique index if not exists makam_yardimci_kadro on oyun.makam_yardimci(tur, coalesce(bakanlik, ''), coalesce(il_id, 0)) where bitis is null;
create unique index if not exists makam_yardimci_kisi on oyun.makam_yardimci(user_id) where bitis is null;
create index if not exists makam_yardimci_amir on oyun.makam_yardimci(amir);
alter table oyun.makam_yardimci enable row level security;
revoke all on oyun.makam_yardimci from public, anon, authenticated;

create or replace function oyun.makam_yrd_amir(p_tur text, p_bakanlik text, p_il smallint)
 returns uuid language sql stable set search_path to ''
as $function$
  select case p_tur
    when 'bakan' then (select m.user_id from oyun.makamlar m where m.tur = 'bakan' and m.bakanlik = p_bakanlik and m.bit is null order by m.bas desc limit 1)
    when 'bel' then (select m.user_id from oyun.makamlar m where m.tur = 'bel' and m.il_id = p_il and m.bit is null order by m.bas desc limit 1)
    when 'vali' then (select a.hedef from oyun.icisleri_atama a where a.tur = 'vali' and a.il_id = p_il and a.durum = 'aktif' and (a.bitis is null or a.bitis > oyun.simdi()) order by a.id desc limit 1) end
$function$;

create or replace function oyun.makam_yrd_ad(p_tur text, p_bakanlik text, p_il smallint)
 returns text language sql stable set search_path to ''
as $function$
  select case p_tur
    when 'bakan' then (select replace(b.ad, 'Bakanlığı', 'Bakan Yardımcısı') from oyun.bakanliklar b where b.kod = p_bakanlik)
    when 'bel' then (select i.ad || ' Belediye Başkan Yardımcısı' from oyun.iller i where i.id = p_il)
    when 'vali' then (select i.ad || ' Vali Yardımcısı' from oyun.iller i where i.id = p_il) end
$function$;

create or replace function oyun.makam_yrd_unvan(u uuid)
 returns text language sql stable set search_path to ''
as $function$
  select oyun.makam_yrd_ad(y.tur, y.bakanlik, y.il_id) from oyun.makam_yardimci y
   where y.user_id = u and y.bitis is null and y.amir = oyun.makam_yrd_amir(y.tur, y.bakanlik, y.il_id) limit 1
$function$;

create or replace function oyun.makam_yrd_gunluk(p_tur text)
 returns numeric language sql stable set search_path to ''
as $function$
  select round(oyun.makam_maasi('mv', null) / 30 * case p_tur when 'bakan' then 0.5 else 0.4 end)
$function$;

-- Neden yardımcı olamaz? (null = olabilir). Kişi başına tek görev kuralı.
create or replace function oyun.makam_yrd_engel(u uuid, p_tur text, p_amir uuid)
 returns text language plpgsql stable set search_path to ''
as $function$
declare h oyun.profiller; g text;
begin
  select * into h from oyun.profiller where id = u;
  if h.id is null or coalesce(h.yasakli, false) then return 'Oyuncu bulunamadı.'; end if;
  if h.olusturma > oyun.simdi() - interval '3 days' then return 'Yardımcı olmak için hesabın en az 3 günlük olması gerekir.'; end if;
  if p_amir is not null and oyun.bagli_hesap_mi(p_amir, u) then return 'Bağlantılı hesaplar birbirinin yardımcısı olamaz.'; end if;
  g := coalesce(oyun.oda_siyasi_gorev(u), oyun.vali_devlet_gorevi(u));
  if g is not null then return format('%s başka bir görevde (%s); yardımcılık ayrı bir oyuncuya verilir.', h.kad, g); end if;
  if exists (select 1 from oyun.oda where baskan = u) then return format('%s ticaret odası başkanı; yardımcılık ayrı bir oyuncuya verilir.', h.kad); end if;
  if p_tur = 'vali' and h.parti_id is not null then return 'Vali yardımcısı partisiz olmalı (valilik tarafsızdır).'; end if;
  return null;
end $function$;

create or replace function oyun.makam_yrd_bitir(p_id bigint, p_neden text, t timestamptz)
 returns void language plpgsql security definer set search_path to ''
as $function$
declare y oyun.makam_yardimci; ad text;
begin
  update oyun.makam_yardimci set bitis = t, bitis_neden = p_neden where id = p_id and bitis is null returning * into y;
  if y.id is null then return; end if;
  ad := oyun.makam_yrd_ad(y.tur, y.bakanlik, y.il_id);
  perform oyun.bildir(y.user_id, format('%s görevin sona erdi. %s', ad, p_neden), t);
  if oyun.makam_yrd_amir(y.tur, y.bakanlik, y.il_id) = y.amir then
    perform oyun.bildir(y.amir, format('%s %s görevinden ayrıldı. %s Makam ajandandan yeni yardımcı seçebilirsin.', ad, oyun.kad(y.user_id), p_neden), t);
  end if;
  perform oyun.olay('makam', format('%s %s görevinden ayrıldı. %s', ad, oyun.kad(y.user_id), p_neden), y.il_id, null, t);
end $function$;

-- Kadro doluyken "seç", boşken "görevden al" görünmez
create or replace function oyun.rp_gorunur(p_kod text, p_makam text, p_bakanlik text, p_il smallint)
 returns boolean language sql stable set search_path to ''
as $function$
  select case when p_kod !~ '_yrd_(ata|al)$' then true
    else exists (select 1 from oyun.makam_yardimci y where y.bitis is null and y.tur = p_makam
                  and y.bakanlik is not distinct from case when p_makam = 'bakan' then p_bakanlik end
                  and y.il_id is not distinct from case when p_makam <> 'bakan' then p_il end
                  and y.amir = oyun.makam_yrd_amir(y.tur, y.bakanlik, y.il_id)) = (p_kod ~ '_al$') end
$function$;

create or replace function oyun.rp_ozel(p_kod text, u uuid, p_makam text, p_bakanlik text, p_il smallint, p_unvan text, p_hedef text, p_metin text, t timestamptz)
 returns void language plpgsql security definer set search_path to ''
as $function$
declare v_bak text := case when p_makam = 'bakan' then p_bakanlik end; v_il smallint := case when p_makam <> 'bakan' then p_il end;
        y oyun.makam_yardimci; h oyun.profiller; e text; ad text; nt text;
begin
  if p_kod ~ '_istifa$' then
    select * into y from oyun.makam_yardimci where user_id = u and bitis is null for update;
    if y.id is null then raise exception 'Bu görevde değilsin.'; end if;
    if p_metin is distinct from 'Evet, istifa ediyorum' then raise exception 'Listeden bir seçim yapmalısın.'; end if;
    perform oyun.makam_yrd_bitir(y.id, 'Kendi isteğiyle istifa etti.', t);
    return;
  end if;
  ad := oyun.makam_yrd_ad(p_makam, v_bak, v_il);
  select * into y from oyun.makam_yardimci x where x.bitis is null and x.tur = p_makam and x.bakanlik is not distinct from v_bak and x.il_id is not distinct from v_il for update;
  if p_kod ~ '_yrd_al$' then
    if y.id is null then raise exception 'Şu anda yardımcın yok.'; end if;
    if p_metin is distinct from 'Evet, görevden al' then raise exception 'Listeden bir seçim yapmalısın.'; end if;
    perform oyun.makam_yrd_bitir(y.id, format('%s %s tarafından görevden alındı.', p_unvan, oyun.kad(u)), t);
    return;
  end if;
  if y.id is not null and y.amir = u then raise exception 'Zaten bir yardımcın var (%). Önce onu görevden almalısın.', oyun.kad(y.user_id); end if;
  if coalesce(btrim(p_hedef), '') = '' then raise exception 'Bir oyuncu seçmelisin.'; end if;
  h := oyun.profil_bul(p_hedef);
  if h.id is null then raise exception 'Oyuncu bulunamadı.'; end if;
  if h.id = u then raise exception 'Kendini yardımcı seçemezsin.'; end if;
  e := oyun.makam_yrd_engel(h.id, p_makam, u);
  if e is not null then raise exception '%', e; end if;
  if oyun.makam_yrd_unvan(h.id) is not null then raise exception '% zaten % olarak görevde.', h.kad, oyun.makam_yrd_unvan(h.id); end if;
  if exists (select 1 from oyun.resmi_kabul_davetleri d where d.davet_eden = u and d.hedef = h.id and d.kod = p_kod and d.durum = 'bekliyor' and d.son_tarih > t) then
    raise exception 'Bu oyuncuya gönderilmiş yanıt bekleyen teklifin var.';
  end if;
  if (select count(*) from oyun.resmi_kabul_davetleri d where d.davet_eden = u and d.kod = p_kod and d.zaman > t - interval '1 day') >= 10 then
    raise exception 'Bir günde en fazla 10 teklif gönderebilirsin.';
  end if;
  update oyun.resmi_kabul_davetleri set durum = 'suresi_doldu', cevap_zaman = t where davet_eden = u and kod = p_kod and durum = 'bekliyor'; -- yeni teklif eskisini geri çeker
  if coalesce(btrim(p_metin), '') <> '' then nt := regexp_replace(oyun.metin_temizle(p_metin, 300), '\s+', ' ', 'g'); end if;
  insert into oyun.resmi_kabul_davetleri(kod, davet_eden, hedef, makam, unvan, bakanlik, il_id, metin, zaman, son_tarih)
  values (p_kod, u, h.id, p_makam, p_unvan, p_bakanlik, v_il,
          format('GÖREV TEKLİFİ: %s olman isteniyor. Kabul edersen göreve başlarsın; günlük maaşı %s ₺.%s', ad, oyun.tl(oyun.makam_yrd_gunluk(p_makam)), coalesce(' Not: ' || nt, '')), t, t + interval '72 hours');
  perform oyun.bildir(h.id, format('Görev teklifi: %s %s seni %s olarak yanında görmek istiyor. Bildirimler ekranındaki resmî makam davetlerinden 72 saat içinde kabul et veya reddet.', p_unvan, oyun.kad(u), ad), t);
end $function$;

create or replace function oyun.makam_yrd_basla(d oyun.resmi_kabul_davetleri, p_unvan text, t timestamptz)
 returns jsonb language plpgsql security definer set search_path to ''
as $function$
declare v_bak text := case when d.makam = 'bakan' then d.bakanlik end; v_il smallint := case when d.makam <> 'bakan' then d.il_id end;
        y oyun.makam_yardimci; e text; ad text; pid bigint; oz text;
begin
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('makam_yardimci'), pg_catalog.hashtext(d.makam || coalesce(v_bak, '') || coalesce(v_il, 0)));
  e := oyun.makam_yrd_engel(d.hedef, d.makam, d.davet_eden);
  if e is not null then raise exception '%', e; end if;
  if oyun.makam_yrd_unvan(d.hedef) is not null then raise exception 'Zaten % olarak görevdesin. Önce o görevden istifa etmelisin.', oyun.makam_yrd_unvan(d.hedef); end if;
  for y in select * from oyun.makam_yardimci x where x.bitis is null
            and (x.user_id = d.hedef or (x.tur = d.makam and x.bakanlik is not distinct from v_bak and x.il_id is not distinct from v_il)) for update loop
    if y.amir = d.davet_eden and y.user_id <> d.hedef then raise exception 'Bu kadro bu arada doldu.'; end if;
    perform oyun.makam_yrd_bitir(y.id, 'Makam sahibi değişti.', t);
  end loop;
  ad := oyun.makam_yrd_ad(d.makam, v_bak, v_il);
  insert into oyun.makam_yardimci(tur, bakanlik, il_id, amir, user_id, bas, son_maas)
  values (d.makam, v_bak, v_il, d.davet_eden, d.hedef, t, (t at time zone 'Europe/Istanbul')::date);
  insert into oyun.resmi_program(kod, user_id, makam, unvan, bakanlik, il_id, hedef, metin, zaman)
  values (d.kod, d.davet_eden, d.makam, p_unvan, d.bakanlik, d.il_id, d.hedef, ad || ' göreve başladı', t) returning id into pid;
  update oyun.resmi_kabul_davetleri set durum = 'kabul', cevap_zaman = t, program_id = pid where id = d.id;
  oz := format('%s %s, %s adlı oyuncuyu %s olarak atadı.', p_unvan, oyun.kad(d.davet_eden), oyun.kad(d.hedef), ad);
  perform oyun.olay('makam', oz, v_il, null, t);
  perform oyun.gazete_ekle('atama', ad || ': ' || oyun.kad(d.hedef), oz, null, t);
  perform oyun.bildir(d.davet_eden, format('%s teklifini kabul etti ve %s olarak göreve başladı.', oyun.kad(d.hedef), ad), t);
  perform oyun.bildir(d.hedef, format('%s olarak göreve başladın. Günlük maaşın %s ₺ (oyuna girdiğin günler). Görevlerin Yönetim bölümündeki makam ajandanda; makamına gelen CİMER başvurularını da yanıtlayabilirsin.', ad, oyun.tl(oyun.makam_yrd_gunluk(d.makam))), t);
  return jsonb_build_object('durum', 'kabul', 'id', d.id, 'program_id', pid);
end $function$;

create or replace function oyun.makam_yrd_tick()
 returns integer language plpgsql security definer set search_path to ''
as $function$
declare t timestamptz := oyun.simdi(); bugun date := (oyun.simdi() at time zone 'Europe/Istanbul')::date; y oyun.makam_yardimci; e text; n int := 0;
begin
  if not pg_try_advisory_xact_lock(hashtext('oyun.makam_yrd_tick')) then return 0; end if;
  for y in select * from oyun.makam_yardimci where bitis is null loop
    if oyun.makam_yrd_amir(y.tur, y.bakanlik, y.il_id) is distinct from y.amir then
      perform oyun.makam_yrd_bitir(y.id, 'Makam sahibi değişti.', t); n := n + 1; continue;
    end if;
    e := oyun.makam_yrd_engel(y.user_id, y.tur, null);
    if e is not null then perform oyun.makam_yrd_bitir(y.id, 'Başka bir görev ya da durum nedeniyle: ' || e, t); n := n + 1; continue; end if;
    if y.son_maas < bugun and exists (select 1 from oyun.profiller p where p.id = y.user_id and p.son_gorulme > t - interval '36 hours') then
      perform oyun.para_islem(y.user_id, oyun.makam_yrd_gunluk(y.tur), 'maas', oyun.makam_yrd_ad(y.tur, y.bakanlik, y.il_id) || ' maaşı (1 gün)', t);
      update oyun.makam_yardimci set son_maas = bugun where id = y.id; n := n + 1;
    end if;
  end loop;
  return n;
end $function$;

revoke all on function oyun.makam_yrd_amir(text,text,smallint), oyun.makam_yrd_ad(text,text,smallint), oyun.makam_yrd_unvan(uuid), oyun.makam_yrd_gunluk(text),
  oyun.makam_yrd_engel(uuid,text,uuid), oyun.makam_yrd_bitir(bigint,text,timestamptz), oyun.rp_gorunur(text,text,text,smallint),
  oyun.rp_ozel(text,uuid,text,text,smallint,text,text,text,timestamptz), oyun.makam_yrd_basla(oyun.resmi_kabul_davetleri,text,timestamptz), oyun.makam_yrd_tick() from public, anon, authenticated;

-- ---------- B2) YARDIMCI KADROSU: BAĞLANTILAR ----------
insert into oyun.resmi_program_tur(kod, makam, kategori, ad, aciklama, sira, bekleme_saat, il_mod, hedef, il_etki, kidem_yapan, kidem_hedef, secenekler, metin_ipucu) values
 ('bk_yrd_ata','bakan','Kabul','Bakan yardımcısı seç','Bir oyuncuya bakan yardımcılığı teklif edersin. Kabul ederse göreve başlar: günlük maaş alır, bakanlığına gelen CİMER başvurularını yanıtlayabilir, kabul ve saha ziyareti yapabilir. Başka görevi olmayan bir oyuncu seçmelisin.',90,24,'yok',true,'{}',0,0,null,'Ona iletmek istediğin not'),
 ('bk_yrd_al','bakan','Kabul','Bakan yardımcısını görevden al','Yardımcının görevi hemen sona erer; yerine yenisini seçebilirsin.',91,0,'yok',false,'{}',0,0,'["Evet, görevden al"]',null),
 ('bl_yrd_ata','bel','Kabul','Belediye başkan yardımcısı seç','Bir oyuncuya başkan yardımcılığı teklif edersin. Kabul ederse göreve başlar: günlük maaş alır, belediyene gelen CİMER başvurularını yanıtlayabilir, kabul ve mahalle ziyareti yapabilir. Başka görevi olmayan bir oyuncu seçmelisin.',90,24,'yok',true,'{}',0,0,null,'Ona iletmek istediğin not'),
 ('bl_yrd_al','bel','Kabul','Başkan yardımcısını görevden al','Yardımcının görevi hemen sona erer; yerine yenisini seçebilirsin.',91,0,'yok',false,'{}',0,0,'["Evet, görevden al"]',null),
 ('vl_yrd_ata','vali','Kabul','Vali yardımcısı seç','Partisiz bir oyuncuya vali yardımcılığı teklif edersin. Kabul ederse göreve başlar: günlük maaş alır, valiliğe gelen CİMER başvurularını yanıtlayabilir, kabul ve ilçe ziyareti yapabilir. Başka görevi olmayan bir oyuncu seçmelisin.',90,24,'yok',true,'{}',0,0,null,'Ona iletmek istediğin not'),
 ('vl_yrd_al','vali','Kabul','Vali yardımcısını görevden al','Yardımcının görevi hemen sona erer; yerine yenisini seçebilirsin.',91,0,'yok',false,'{}',0,0,'["Evet, görevden al"]',null),
 ('by_kabul','bakan_yrd','Kabul','Bakanlıkta kabul','Bakan adına bir oyuncuyu bakanlıkta kabul edersin. Kabul edilen kıdem kazanır.',1,12,'yok',true,'{}',0.1,0.3,null,'Görüşmenin konusu'),
 ('by_saha','bakan_yrd','Ziyaret','İl saha ziyareti','Seçtiğin ilde bakanlığın işlerini yerinde incelersin.',2,48,'sec',false,'{"memnuniyet":0.3}',0.15,0,null,'Ziyaret edilen yer ve not'),
 ('by_istifa','bakan_yrd','Program','Görevden istifa et','Bakan yardımcılığı görevin hemen sona erer.',9,0,'yok',false,'{}',0,0,'["Evet, istifa ediyorum"]',null),
 ('ly_kabul','bel_yrd','Kabul','Belediyede kabul','Başkan adına bir oyuncuyu belediyede kabul edersin. Kabul edilen kıdem kazanır.',1,12,'yok',true,'{}',0.1,0.3,null,'Görüşmenin konusu'),
 ('ly_saha','bel_yrd','Ziyaret','Mahalle ziyareti','Mahallede esnafı ve vatandaşı dinleyip eksikleri not alırsın.',2,48,'kendi',false,'{"memnuniyet":0.3}',0.15,0,null,'Ziyaret edilen mahalle ve not'),
 ('ly_istifa','bel_yrd','Program','Görevden istifa et','Başkan yardımcılığı görevin hemen sona erer.',9,0,'yok',false,'{}',0,0,'["Evet, istifa ediyorum"]',null),
 ('vy_kabul','vali_yrd','Kabul','Valilikte kabul','Vali adına bir oyuncuyu valilikte kabul edersin. Kabul edilen kıdem kazanır.',1,12,'yok',true,'{}',0.1,0.3,null,'Görüşmenin konusu'),
 ('vy_saha','vali_yrd','Ziyaret','İlçe ziyareti','İlçede kaymakamlık ve muhtarlarla sorunları yerinde görüşürsün.',2,48,'kendi',false,'{"memnuniyet":0.3}',0.15,0,null,'Ziyaret edilen ilçe ve not'),
 ('vy_istifa','vali_yrd','Program','Görevden istifa et','Vali yardımcılığı görevin hemen sona erer.',9,0,'yok',false,'{}',0,0,'["Evet, istifa ediyorum"]',null)
on conflict (kod) do update set makam = excluded.makam, kategori = excluded.kategori, ad = excluded.ad, aciklama = excluded.aciklama, sira = excluded.sira,
  bekleme_saat = excluded.bekleme_saat, il_mod = excluded.il_mod, hedef = excluded.hedef, il_etki = excluded.il_etki, kidem_yapan = excluded.kidem_yapan,
  kidem_hedef = excluded.kidem_hedef, secenekler = excluded.secenekler, metin_ipucu = excluded.metin_ipucu;
insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira) values ('makam_yardimci', 'select oyun.makam_yrd_tick()', 30, 11, 85) on conflict (adim) do nothing;

do $yama$
declare d text; y text;
begin
  d := pg_get_functiondef('oyun.rp_makamlar(uuid)'::regprocedure);
  if position('makam_yardimci' in d) = 0 then
    y := replace(d, 'and (a.bitis is null or a.bitis > oyun.simdi())' || E'\n$function$', 'and (a.bitis is null or a.bitis > oyun.simdi())
  union all
  select y.tur || ''_yrd'', y.il_id, y.bakanlik, oyun.makam_yrd_ad(y.tur, y.bakanlik, y.il_id)
  from oyun.makam_yardimci y where y.user_id = u and y.bitis is null and y.amir = oyun.makam_yrd_amir(y.tur, y.bakanlik, y.il_id)' || E'\n$function$');
    if y = d then raise exception 'rp_makamlar yaması tutmadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('public.resmi_program_panel()'::regprocedure);
  if position('rp_gorunur' in d) = 0 then
    y := replace(d, 'where k.makam = r.makam))', 'where k.makam = r.makam and oyun.rp_gorunur(k.kod, r.makam, r.bakanlik, r.il_id)))');
    if y = d then raise exception 'panel yaması 1 tutmadı'; end if; d := y;
    y := replace(d, '''bakan'',''vali'',''bel'',''mv'']', '''bakan'',''vali'',''bel'',''bakan_yrd'',''vali_yrd'',''bel_yrd'',''mv'']');
    if y = d then raise exception 'panel yaması 2 tutmadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('public.resmi_program_yap(text,integer,text,text)'::regprocedure);
  if position('RP_OZEL' in d) = 0 then
    y := replace(d, E'  if k.il_mod = ''sec'' then\n', E'  if k.kod ~ ''^(bk|bl|vl)_yrd_(ata|al)$|^(by|ly|vy)_istifa$'' then /*RP_OZEL*/
    perform oyun.rp_ozel(k.kod, p.id, r.makam, r.bakanlik, r.il_id, r.unvan, p_hedef, p_metin, t);
    return public.resmi_program_panel();
  end if;
  if k.il_mod = ''sec'' then\n');
    if y = d then raise exception 'resmi_program_yap yaması tutmadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('public.resmi_kabul_yanit(bigint,boolean)'::regprocedure);
  if position('makam_yrd_basla' in d) = 0 then
    y := replace(d, 'RAISE EXCEPTION ''Davet gönderen kişi artık ilgili makamda değil.''; END IF;', 'RAISE EXCEPTION ''Davet gönderen kişi artık ilgili makamda değil.''; END IF;
  IF d.kod ~ ''_yrd_ata$'' THEN RETURN oyun.makam_yrd_basla(d, r.unvan, t); END IF;');
    if y = d then raise exception 'resmi_kabul_yanit yaması 1 tutmadı'; end if; d := y;
    y := replace(d, 'format(''%s, %s makam kabul davetini reddetti.'', p.kad, d.unvan)', 'format(case when d.kod ~ ''_yrd_ata$'' then ''%s, %s yardımcılığı teklifini reddetti.'' else ''%s, %s makam kabul davetini reddetti.'' end, p.kad, d.unvan)');
    if y = d then raise exception 'resmi_kabul_yanit yaması 2 tutmadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('oyun.unvan_hesap(uuid)'::regprocedure);
  if position('makam_yrd_unvan' in d) = 0 then
    y := replace(d, 'select oyun.unvan_hesap_asil(u) t', 'select coalesce(oyun.unvan_hesap_asil(u), oyun.makam_yrd_unvan(u)) t');
    if y = d then raise exception 'unvan_hesap yaması tutmadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('oyun.unvan_yenile()'::regprocedure);
  if position('makam_yardimci' in d) = 0 then
    y := replace(d, 'where b.aktif and b.bitis is null' || E'\n', 'where b.aktif and b.bitis is null' || E'\n    union select y.user_id from oyun.makam_yardimci y where y.bitis is null\n');
    if y = d then raise exception 'unvan_yenile yaması tutmadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('oyun.cimer_yanitlayabilir(oyun.cimer_basvuru,uuid)'::regprocedure);
  if position('makam_yardimci' in d) = 0 then
    y := replace(d, 'where tur = ''cb_yardimcisi'' and user_id = u and bit is null)))', 'where tur = ''cb_yardimcisi'' and user_id = u and bit is null))
    or exists (select 1 from oyun.makam_yardimci y where y.user_id = u and y.bitis is null and y.amir = oyun.cimer_muhatap(b)
                and ((b.hedef = ''bakanlik'' and y.tur = ''bakan'' and y.bakanlik = b.bakanlik) or (b.hedef = ''belediye'' and y.tur = ''bel'' and y.il_id = b.il_id)
                  or (b.hedef = ''valilik'' and y.tur = ''vali'' and y.il_id = b.il_id))))');
    if y = d then raise exception 'cimer_yanitlayabilir yaması tutmadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('oyun._cimer_gelen_ids(uuid,timestamptz)'::regprocedure);
  if position('makam_yardimci' in d) = 0 then
    y := replace(d, '      and (case b.hedef when ''cb''', '      and ((case b.hedef when ''cb''');
    if y = d then raise exception 'cimer_gelen yaması 1 tutmadı'; end if; d := y;
    y := replace(d, 'end) in (select id from kim))', 'end) in (select id from kim)
        or exists (select 1 from oyun.makam_yardimci y where y.user_id = u and y.bitis is null
                    and ((b.hedef = ''bakanlik'' and y.tur = ''bakan'' and y.bakanlik = b.bakanlik and y.amir = bk.user_id)
                      or (b.hedef = ''belediye'' and y.tur = ''bel'' and y.il_id = b.il_id and y.amir = bl.user_id)
                      or (b.hedef = ''valilik'' and y.tur = ''vali'' and y.il_id = b.il_id and y.amir = vl.hedef)))))');
    if y = d then raise exception 'cimer_gelen yaması 2 tutmadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('public.cimer_yanitla(bigint,text,text,text)'::regprocedure);
  if position('makam_yrd_unvan' in d) = 0 then
    y := replace(d, ''' (Cumhurbaşkanı Yardımcısı '' || oyun.kad(p.id)', ''' ('' || coalesce(oyun.makam_yrd_unvan(p.id), ''Cumhurbaşkanı Yardımcısı'') || '' '' || oyun.kad(p.id)');
    if y = d then raise exception 'cimer_yanitla yaması tutmadı'; end if; execute y;
  end if;
  d := pg_get_functiondef((select oid from pg_proc where proname = 'durum' and pronamespace = 'public'::regnamespace));
  if position('YRD_MAKAM' in d) = 0 then
    y := replace(d, 'a.durum = ''aktif'' and (a.bitis is null or a.bitis > t) limit 1' || E'\n      ), ''[]''::jsonb),', 'a.durum = ''aktif'' and (a.bitis is null or a.bitis > t) limit 1' || E'\n      ), ''[]''::jsonb) || /*YRD_MAKAM*/ coalesce((
        select jsonb_build_array(jsonb_build_object(''tur'',oyun.makam_yrd_ad(y.tur,y.bakanlik,y.il_id),''il_id'',y.il_id,''il_ad'',null,''bas'',y.bas,''kaynak'',''atama'',''bakanlik'',null,''bakanlik_ad'',null,
                 ''yardimci'',true,''gunluk_maas'',oyun.makam_yrd_gunluk(y.tur)))
        from oyun.makam_yardimci y where y.user_id = p.id and y.bitis is null and y.amir = oyun.makam_yrd_amir(y.tur,y.bakanlik,y.il_id) limit 1
      ), ''[]''::jsonb),');
    if y = d then raise exception 'durum yaması tutmadı'; end if; execute y;
  end if;
end $yama$;

-- ---------- C) ASGARİ ÜCRET TESPİT KOMİSYONU ----------
create table if not exists oyun.asgari_komisyon (
  id bigint generated always as identity primary key,
  tur text not null check (tur in ('olagan','olaganustu')),
  bas timestamptz not null, bit timestamptz not null,
  durum text not null default 'acik' check (durum in ('acik','bitti')),
  taban numeric not null, secenekler jsonb not null, sonuc numeric, sonuc_metin text,
  cagiran uuid references oyun.profiller(id), hatirlatildi boolean not null default false);
create unique index if not exists asgari_komisyon_tek_acik on oyun.asgari_komisyon((1)) where durum = 'acik';
create table if not exists oyun.asgari_komisyon_uye (
  komisyon_id bigint not null references oyun.asgari_komisyon(id), user_id uuid not null references oyun.profiller(id),
  kesim text not null check (kesim in ('devlet','isci','isveren')), sifat text not null, oy numeric, oy_zaman timestamptz,
  primary key (komisyon_id, user_id));
create index if not exists asgari_komisyon_uye_kisi on oyun.asgari_komisyon_uye(user_id);
alter table oyun.asgari_komisyon enable row level security;
alter table oyun.asgari_komisyon_uye enable row level security;
revoke all on oyun.asgari_komisyon, oyun.asgari_komisyon_uye from public, anon, authenticated;

create or replace function oyun.asgari_kesim_ad(k text) returns text language sql immutable set search_path to ''
as $function$ select case k when 'devlet' then 'Devlet' when 'isci' then 'İşçi' else 'İşveren' end $function$;

create or replace function oyun.asgari_kom_ac(p_tur text, p_cagiran uuid, p_bit timestamptz, t timestamptz)
 returns bigint language plpgsql security definer set search_path to ''
as $function$
declare kid bigint; v_taban numeric; n int; r record;
begin
  select asgari into v_taban from oyun.ulke where id = 1;
  insert into oyun.asgari_komisyon(tur, bas, bit, taban, cagiran, secenekler)
  select p_tur, t, p_bit, v_taban, p_cagiran,
         (select jsonb_agg(jsonb_build_object('t', q.tutar, 'm', case when q.y = 0 then oyun.tl(q.tutar) || ' ₺ (artış yok)' else oyun.tl(q.tutar) || ' ₺ (%' || q.y || ' artış)' end) order by q.y)
            from (select y, case when y = 0 then v_taban else round(v_taban * (100 + y) / 100, -2) end tutar from unnest(array[0,3,5,8,10,12,15,20]) y) q)
  returning id into kid;
  -- Devlet kesimi
  insert into oyun.asgari_komisyon_uye(komisyon_id, user_id, kesim, sifat)
  select kid, q.u, 'devlet', q.s from (
    select distinct on (x.u) x.u, x.s, x.o from (
      select m.user_id u, (select replace(b.ad, 'Bakanlığı', 'Bakanı') from oyun.bakanliklar b where b.kod = m.bakanlik) || case m.bakanlik when 'calisma' then ' (komisyon başkanı)' else '' end s,
             case m.bakanlik when 'calisma' then 1 else 2 end o
        from oyun.makamlar m where m.tur = 'bakan' and m.bakanlik in ('calisma','maliye') and m.bit is null
      union all select oyun.yurutme_user(), oyun.yurutme_unvan(), 3
      union all select m.user_id, 'Cumhurbaşkanı Yardımcısı', 4 from oyun.makamlar m where m.tur = 'cb_yardimcisi' and m.bit is null) x
     where x.u is not null order by x.u, x.o) q
    join oyun.profiller p on p.id = q.u and not coalesce(p.yasakli, false) order by q.o limit 5 on conflict do nothing;
  -- İşçi kesimi: en çok üyeli 5 işçi sendikasının başkanları
  insert into oyun.asgari_komisyon_uye(komisyon_id, user_id, kesim, sifat)
  select kid, q.baskan, 'isci', q.ad || ' Başkanı' from (
    select distinct on (i.baskan) i.baskan, i.ad, (select count(*) from oyun.isen_uye u where u.sendika_id = i.id) n
      from oyun.isen i join oyun.profiller p on p.id = i.baskan and not coalesce(p.yasakli, false)
     where not i.kapali and not exists (select 1 from oyun.asgari_komisyon_uye k where k.komisyon_id = kid and k.user_id = i.baskan)
     order by i.baskan, n desc) q where q.n >= 2 order by q.n desc limit 5 on conflict do nothing;
  -- İşveren kesimi: TOBB, en büyük 3 işveren sendikası, sonra büyük illerin oda başkanları
  insert into oyun.asgari_komisyon_uye(komisyon_id, user_id, kesim, sifat)
  select kid, q.u, 'isveren', q.s from (
    select distinct on (x.u) x.u, x.s, x.o, x.b from (
      select o.baskan u, 'TOBB Başkanı' s, 1 o, 0::numeric b from oyun.oda o where o.il_id = 0
      union all (select s.baskan, s.ad || ' Başkanı', 2, (select count(*) from oyun.sendika_uye u where u.sendika_id = s.id)::numeric
                   from oyun.sendika s join oyun.profiller p on p.id = s.baskan and not coalesce(p.yasakli, false)
                  where not s.kapali and (select count(*) from oyun.sendika_uye u where u.sendika_id = s.id) >= 2
                    and not exists (select 1 from oyun.asgari_komisyon_uye k where k.komisyon_id = kid and k.user_id = s.baskan) order by 4 desc limit 3)
      union all select o.baskan, i.ad || ' Ticaret Odası Başkanı', 3, i.mv::numeric from oyun.oda o join oyun.iller i on i.id = o.il_id) x
     where x.u is not null and not exists (select 1 from oyun.asgari_komisyon_uye k where k.komisyon_id = kid and k.user_id = x.u)
     order by x.u, x.o, x.b desc) q
    join oyun.profiller p on p.id = q.u and not coalesce(p.yasakli, false) order by q.o, q.b desc limit 5 on conflict do nothing;
  select count(*) into n from oyun.asgari_komisyon_uye where komisyon_id = kid;
  for r in select * from oyun.asgari_komisyon_uye where komisyon_id = kid loop
    perform oyun.bildir(r.user_id, format('Asgari Ücret Tespit Komisyonu toplandı. %s kesimi üyesisin (%s). Devlet › Hükümet ekranındaki "Devlet protokolü" düğmesine bas; "Asgari ücret oyunu kullan" kartından %s tarihine kadar oy verebilirsin; oyunu değiştirebilirsin.',
      oyun.asgari_kesim_ad(r.kesim), r.sifat, to_char(p_bit at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')), t);
  end loop;
  perform oyun.gazete_ekle('duyuru', format('Asgari Ücret Tespit Komisyonu %s toplantıya çağrıldı', case p_tur when 'olagan' then 'olağan' else 'olağanüstü' end),
    format('Bugünkü asgari ücret %s ₺. Komisyonda %s üye var: %s. Oylama %s tarihinde biter; sonuç devlet, işçi ve işveren kesimlerinin ortak noktasıdır.', oyun.tl(v_taban), n,
      (select string_agg(format('%s: %s', oyun.asgari_kesim_ad(z.kesim), z.l), ' · ' order by z.kesim) from (select kesim, string_agg(oyun.kad(user_id), ', ') l from oyun.asgari_komisyon_uye where komisyon_id = kid group by kesim) z),
      to_char(p_bit at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')), null, t);
  perform oyun.olay('ekonomi', format('Asgari Ücret Tespit Komisyonu %s toplandı: devlet, işçi ve işveren temsilcileri yeni asgari ücreti oyluyor.', case p_tur when 'olagan' then 'olağan olarak' else 'olağanüstü' end), null, null, t);
  return kid;
end $function$;

create or replace function oyun.asgari_oy(u uuid, p_metin text, t timestamptz)
 returns void language plpgsql security definer set search_path to ''
as $function$
declare k oyun.asgari_komisyon; v numeric;
begin
  select * into k from oyun.asgari_komisyon where durum = 'acik' and bit > t for share;
  if k.id is null then raise exception 'Açık bir komisyon toplantısı yok.'; end if;
  select (x->>'t')::numeric into v from jsonb_array_elements(k.secenekler) x where x->>'m' = p_metin limit 1;
  if v is null then raise exception 'Listeden bir seçim yapmalısın.'; end if;
  update oyun.asgari_komisyon_uye set oy = v, oy_zaman = t where komisyon_id = k.id and user_id = u;
  if not found then raise exception 'Bu toplantıda komisyon üyesi değilsin.'; end if;
end $function$;

create or replace function oyun.asgari_kom_kapat(p_id bigint, t timestamptz)
 returns void language plpgsql security definer set search_path to ''
as $function$
declare k oyun.asgari_komisyon; s int; v int; x numeric; mev numeric; yeni numeric; oylar text; bas text; mt text; imza uuid;
begin
  select * into k from oyun.asgari_komisyon where id = p_id and durum = 'acik' for update;
  if k.id is null then return; end if;
  select asgari into mev from oyun.ulke where id = 1 for update;
  with m as (select kesim, count(*) n, percentile_cont(0.5) within group (order by oy)::numeric o from oyun.asgari_komisyon_uye where komisyon_id = k.id and oy is not null group by kesim)
  select count(*), coalesce(sum(n), 0), percentile_cont(0.5) within group (order by o)::numeric,
         string_agg(format('%s kesimi %s ₺ (%s oy)', oyun.asgari_kesim_ad(kesim), oyun.tl(o), n), ', ' order by kesim) into s, v, x, oylar from m;
  if s >= 2 and v >= 3 then yeni := greatest(mev, least(round(x, -2), round(k.taban * 1.2, -2))); else yeni := mev; end if;
  if yeni > mev then
    select coalesce((select user_id from oyun.asgari_komisyon_uye where komisyon_id = k.id and sifat like '%komisyon başkanı%' limit 1),
                    (select user_id from oyun.asgari_komisyon_uye where komisyon_id = k.id and oy is not null order by oy_zaman limit 1)) into imza;
    update oyun.ulke set asgari = yeni where id = 1;
    insert into oyun.politika_kayit(kod, eski, yeni, user_id, makam, zaman) values ('asgari', mev, yeni, imza, 'komisyon', t);
    bas := format('Asgari ücret: %s ₺ → %s ₺', oyun.tl(mev), oyun.tl(yeni));
    mt := format('Asgari Ücret Tespit Komisyonu kararı. %s.', oylar);
  else
    bas := format('Asgari ücret değişmedi: %s ₺', oyun.tl(mev));
    mt := case when s >= 2 and v >= 3 then format('Asgari Ücret Tespit Komisyonu artış yapmadı. %s.', oylar)
               else 'Asgari Ücret Tespit Komisyonunda karar için en az iki kesimden toplam 3 oy gerekir; yeterli oy kullanılmadı.' || coalesce(' ' || oylar || '.', '') end;
  end if;
  update oyun.asgari_komisyon set durum = 'bitti', sonuc = yeni, sonuc_metin = mt where id = k.id;
  perform oyun.gazete_ekle('duyuru', bas, mt || coalesce(' Oylar: ' || (select string_agg(format('%s (%s) %s ₺', oyun.kad(user_id), sifat, oyun.tl(oy)), '; ' order by kesim, oy desc)
      from oyun.asgari_komisyon_uye where komisyon_id = k.id and oy is not null) || '.', ''), null, t);
  perform oyun.olay('ekonomi', bas || '. ' || mt, null, null, t);
  perform oyun.bildir(u.user_id, bas || '. ' || mt, t) from oyun.asgari_komisyon_uye u where u.komisyon_id = k.id;
end $function$;

-- Yürütme başkanı ya da Çalışma Bakanı artık tek başına belirlemez: açık toplantıda oyunu yazar, yoksa olağanüstü toplantı çağırır
create or replace function oyun.asgari_cagri(u uuid, p_unvan text, p_deger numeric, t timestamptz)
 returns jsonb language plpgsql security definer set search_path to ''
as $function$
declare k oyun.asgari_komisyon; s record; sec record; son timestamptz; g int := extract(day from t at time zone 'Europe/Istanbul')::int; kid bigint;
begin
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('oyun.asgari_komisyon'));
  select * into s from oyun.politika_sinir('asgari');
  if p_deger is null or p_deger < s.alt or p_deger > s.ust then raise exception 'Asgari ücret düşürülemez; teklifin % ₺ ile % ₺ arasında olmalı.', oyun.tl(s.alt), oyun.tl(s.ust); end if;
  select * into k from oyun.asgari_komisyon where durum = 'acik' limit 1;
  if k.id is not null then
    if k.bit <= t then raise exception 'Oylama bitti; sonuç birazdan açıklanacak.'; end if;
    if not exists (select 1 from oyun.asgari_komisyon_uye where komisyon_id = k.id and user_id = u) then
      raise exception 'Asgari Ücret Tespit Komisyonu toplantıda. Üyeler toplantı açılırken belirlendi; sonuç % tarihinde açıklanır.', to_char(k.bit at time zone 'Europe/Istanbul', 'DD.MM HH24:MI');
    end if;
    kid := k.id;
  else
    if g between 20 and 27 then raise exception 'Olağan toplantı ayın 25''inde kendiliğinden açılıyor; bu tarihe yakın olağanüstü toplantı çağrılamaz.'; end if;
    select greatest((select max(c.bit) + interval '15 days' from oyun.asgari_komisyon c), (select max(p.zaman) + interval '7 days' from oyun.politika_kayit p where p.kod = 'asgari')) into son;
    if son > t then raise exception 'Komisyon % tarihinden sonra yeniden olağanüstü toplanabilir. Olağan toplantı her ayın 25''indedir.', to_char(son at time zone 'Europe/Istanbul', 'DD.MM HH24:MI'); end if;
    kid := oyun.asgari_kom_ac('olaganustu', u, t + interval '48 hours', t);
    select * into k from oyun.asgari_komisyon where id = kid;
  end if;
  select (x->>'t')::numeric tutar, x->>'m' m into sec from jsonb_array_elements(k.secenekler) x order by abs((x->>'t')::numeric - p_deger) limit 1;
  update oyun.asgari_komisyon_uye set oy = sec.tutar, oy_zaman = t where komisyon_id = kid and user_id = u;
  perform oyun.bildir(u, format('Asgari ücret teklifin komisyona oy olarak yazıldı: %s. Sonuç %s tarihinde açıklanır.', sec.m, to_char(k.bit at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')), t);
  return jsonb_build_object('tamam', true, 'kod', 'asgari', 'eski', k.taban, 'yeni', k.taban, 'komisyon', true, 'oy', sec.m, 'bit', k.bit, 'etki', '{}'::jsonb);
end $function$;

create or replace function oyun.asgari_kom_tick()
 returns integer language plpgsql security definer set search_path to ''
as $function$
declare t timestamptz := oyun.simdi(); y timestamp := oyun.simdi() at time zone 'Europe/Istanbul'; ay timestamp := date_trunc('month', oyun.simdi() at time zone 'Europe/Istanbul');
        b timestamptz; k record; n int := 0;
begin
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('oyun.asgari_komisyon'));
  for k in select id from oyun.asgari_komisyon where durum = 'acik' and bit <= t loop perform oyun.asgari_kom_kapat(k.id, t); n := n + 1; end loop;
  for k in update oyun.asgari_komisyon set hatirlatildi = true where durum = 'acik' and not hatirlatildi and bit <= t + interval '8 hours' returning id, bit loop
    perform oyun.bildir(u.user_id, format('Asgari Ücret Tespit Komisyonunda oyunu henüz kullanmadın. Oylama %s tarihinde bitiyor.', to_char(k.bit at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')), t)
      from oyun.asgari_komisyon_uye u where u.komisyon_id = k.id and u.oy is null;
  end loop;
  b := (ay + interval '26 days 20 hours') at time zone 'Europe/Istanbul';
  if y >= ay + interval '24 days 12 hours' and t < b - interval '24 hours'
     and not exists (select 1 from oyun.asgari_komisyon where durum = 'acik' or (tur = 'olagan' and bas >= ay at time zone 'Europe/Istanbul')) then
    perform oyun.asgari_kom_ac('olagan', null, b, t); n := n + 1;
  end if;
  return n;
end $function$;

insert into oyun.resmi_program_tur(kod, makam, kategori, ad, aciklama, sira, bekleme_saat, secenekler) values
 ('au_oy','asgari_kom','Program','Asgari ücret oyunu kullan','Yeni asgari ücret için önerini seç. Her kesimin orta oyu alınır; üç kesimin ortadaki değeri yeni asgari ücret olur. Süre bitene kadar oyunu değiştirebilirsin.',1,0,'[]')
on conflict (kod) do update set makam = excluded.makam, ad = excluded.ad, aciklama = excluded.aciklama, bekleme_saat = 0, secenekler = excluded.secenekler;
insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira) values ('asgari_komisyon', 'select oyun.asgari_kom_tick()', 10, 6, 86) on conflict (adim) do nothing;

do $yama$
declare d text; y text;
begin
  d := pg_get_functiondef('oyun.rp_makamlar(uuid)'::regprocedure);
  if position('asgari_kom' in d) = 0 then
    y := regexp_replace(d, E'\\n\\$function\\$\\s*$', E'\n  union all\n  select ''asgari_kom'', null::smallint, null, ''Asgari ücret · '' || coalesce(''oyun '' || oyun.tl(k.oy) || '' ₺'', oyun.asgari_kesim_ad(k.kesim) || '' kesimi'')\n  from oyun.asgari_komisyon_uye k join oyun.asgari_komisyon c on c.id = k.komisyon_id and c.durum = ''acik'' and c.bit > oyun.simdi() where k.user_id = u\n$function$\n');
    if y = d then raise exception 'rp_makamlar yaması tutmadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('public.resmi_program_panel()'::regprocedure);
  if position('asgari_kom' in d) = 0 then
    y := replace(d, '''secenekler'', k.secenekler,', '''secenekler'', case when k.kod = ''au_oy'' then (select jsonb_agg(z->''m'') from oyun.asgari_komisyon c, jsonb_array_elements(c.secenekler) z where c.durum = ''acik'') else k.secenekler end,');
    if y = d then raise exception 'panel yaması 1 tutmadı'; end if; d := y;
    y := replace(d, 'array_position(array[''cb''', 'array_position(array[''asgari_kom'',''cb''');
    if y = d then raise exception 'panel yaması 2 tutmadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('public.resmi_program_yap(text,integer,text,text)'::regprocedure);
  if position('asgari_oy' in d) = 0 then
    y := replace(d, E'  if k.il_mod = ''sec'' then\n', E'  if k.kod = ''au_oy'' then perform oyun.asgari_oy(p.id, p_metin, t); return public.resmi_program_panel(); end if;\n  if k.il_mod = ''sec'' then\n');
    if y = d then raise exception 'resmi_program_yap yaması tutmadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('public.politika_ayarla(text,numeric)'::regprocedure);
  if position('asgari_cagri' in d) = 0 then
    y := replace(d, 'ilgili bakan yapabilir.''; end if;', 'ilgili bakan yapabilir.''; end if;
  if p_kod=''asgari'' then return oyun.asgari_cagri(p.id,unvan,p_deger,t); end if;');
    if y = d then raise exception 'politika_ayarla yaması tutmadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('oyun.politika_tanim()'::regprocedure);
  if position('Komisyon' in d) = 0 then
    y := replace(d, 'Herkesin maaşının tabanı. Düşürülemez; bir seferde en fazla %30 artırılabilir. Ekonominin kaldırabileceğinin üstüne çıkarsa enflasyon yükselir.',
      'Herkesin maaşının tabanı. Asgari Ücret Tespit Komisyonu belirler: devlet, işçi ve işveren temsilcileri her ayın 25-27''''sinde oylar. Buradan yazdığın tutar komisyona oyun olarak gider; toplantı yoksa 48 saatlik olağanüstü toplantı çağırır. Düşürülemez; bir seferde en fazla %20 artar.');
    if y = d then raise exception 'politika_tanim yaması tutmadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('oyun.politika_sinir(text)'::regprocedure);
  if position('asgari * 1.3' in d) > 0 then execute replace(d, 'round(u.asgari * 1.3)', 'round(u.asgari * 1.2, -2)'); end if;
  d := pg_get_functiondef('public.ozel_yasa_teklif(text,numeric)'::regprocedure);
  if position('Komisyon' in d) = 0 then
    y := replace(d, E' if p_tur=''asgari'' then\n', E' if p_tur=''asgari'' then\n  raise exception ''Asgari ücreti artık Asgari Ücret Tespit Komisyonu belirliyor (devlet, işçi ve işveren temsilcileri, her ayın 25-27 arası). Meclis kanunuyla değiştirilemez.'';\n');
    if y = d then raise exception 'ozel_yasa_teklif yaması tutmadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('oyun.ozel_yasa_yururluk()'::regprocedure);
  if position('greatest(asgari' in d) = 0 then -- oylamada kalan eski teklif, komisyonun artırdığı ücreti düşüremesin
    y := replace(d, 'set asgari=val,asgari_ref=val', 'set asgari=greatest(asgari,val),asgari_ref=greatest(asgari_ref,val)');
    if y = d then raise exception 'ozel_yasa_yururluk yaması tutmadı'; end if; execute y;
  end if;
  d := pg_get_functiondef('oyun.kanun_etkili_liste()'::regprocedure);
  if position(' asgari ücret,' in d) > 0 then execute replace(d, ' asgari ücret,', ''); end if;
end $yama$;

revoke all on function oyun.asgari_kesim_ad(text), oyun.asgari_kom_ac(text,uuid,timestamptz,timestamptz), oyun.asgari_oy(uuid,text,timestamptz), oyun.asgari_kom_kapat(bigint,timestamptz),
  oyun.asgari_cagri(uuid,text,numeric,timestamptz), oyun.asgari_kom_tick() from public, anon, authenticated;
