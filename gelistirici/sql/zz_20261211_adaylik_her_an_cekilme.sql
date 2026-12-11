-- =====================================================================
--  11.12.2026 · 2026.12.11-2  ADAYLIKTAN HER AN ÇEKİLME + VALİ HAVUZUNDAN HER AN ÇIKMA
--  Ercan: "Genel başkan adayıyken veya herhangi bir yere adayken istediği zaman oyuncu o adaylıktan
--          çekilebilsin, tüm makamlarda. Vali havuzundan da istediği zaman çıkabilsin."
--
--  Önce: seçim adaylıklarının çoğu SANDIK AÇILINCA kilitleniyordu (oy_bas). Baro, sendika, ticaret
--        odası, il kongresi, disiplin kurulu, YM Meclis üyeliği ve kesinleşmiş MV parti listesi
--        "Adaylıklarım" listesinde hiç görünmüyordu. Görevdeki vali havuzdan çıkamıyordu.
--  Şimdi:
--   • Her adaylıktan SANDIK KAPANANA kadar (oylama sürerken de) çekilinebilir. Sandık kapanıp sayım
--     başlayınca çekilme yok (sonuç motoru ve canlı sayım bozulmasın); seçilen görevden istifa eder.
--   • Oylama sürerken çekilen adaya verilen oylar sahiplerine iade edilir ve bildirim gider; seçmen
--     sandık kapanmadan yeniden oy kullanabilir. MV ön seçiminde yalnız o tercih düşer.
--   • MV parti listesinden çekilmede oylar partiye verildiği için oy iadesi olmaz; liste kısalır.
--   • CB 2. turundan çekilmede Anayasa m.101/5: boşalan adaylık ilk turdaki sıralamaya göre ikame edilir.
--   • TBMM Başkanlığı / YM Meclis üyeliği turlu seçimlerinde oylama sırasında çekilen aday elenir,
--     o turdaki oyları iade edilir.
--   • Bütün adaylıklar tek listede (public.adayliklarim) ve tek düğmeyle (public.adaylik_vazgec):
--     mağazadaki eski uygulamada da çalışır (liste sunucudan geliyor), güncelleme gerekmez.
--   • Görevdeki vali "Havuzdan çık" ile görevini bırakıp havuzdan tek adımda çıkar.
--  Başvuru harcı iade edilmez (eskisi gibi). Kayıt: oyun.aday_cekilme_kayit.
--  Tekrar çalıştırılabilir. Uygulamanın çağırdığı işlevlerin imzaları DEĞİŞMEDİ.
-- =====================================================================

create table if not exists oyun.aday_cekilme_kayit(
  id bigserial primary key,
  kaynak text not null,
  secim_id bigint not null,
  user_id uuid not null,
  zaman timestamptz not null default now(),
  iade_oy int not null default 0,
  oylama_sirasinda boolean not null default false
);
create index if not exists aday_cekilme_kayit_su on oyun.aday_cekilme_kayit(secim_id, user_id);
alter table oyun.aday_cekilme_kayit enable row level security;
revoke all on oyun.aday_cekilme_kayit from anon, authenticated;

-- ---------------------------------------------------------------------
-- Ortak: genel seçim sistemindeki (oyun.adaylar) bir adaylığı oylarıyla birlikte kaldırır.
-- Döner: sahibine iade edilen oy sayısı.
-- ---------------------------------------------------------------------
create or replace function oyun.aday_kaydi_cek(p_aday bigint, p_baslik text, t timestamptz)
returns int language plpgsql security definer set search_path to '' as $$
declare a oyun.adaylar; ad text; n int := 0; m int := 0;
begin
  select * into a from oyun.adaylar where id = p_aday for update;
  if a.id is null then return 0; end if;
  ad := oyun.kad(a.user_id);
  -- Tercihli oy (MV ön seçimi): yalnız bu tercih düşer, diğer tercihler kalır.
  with g as (
    update oyun.oylar o
       set tercih_aday_ids = array_remove(o.tercih_aday_ids, a.id),
           aday_id = case when o.aday_id = a.id then (array_remove(o.tercih_aday_ids, a.id))[1] else o.aday_id end
     where o.secim_id = a.secim_id and o.tercih_aday_ids is not null and a.id = any(o.tercih_aday_ids)
    returning o.secmen)
  insert into oyun.bildirimler(user_id, zaman, metin)
  select g.secmen, t, format('Oy verdiğin %s, %s adaylığından çekildi. O tercih hakkın geri verildi; sandık kapanmadan başka bir adaya oy verebilirsin.', ad, p_baslik)
    from g;
  get diagnostics n = row_count;
  delete from oyun.oylar o
   where o.secim_id = a.secim_id and o.tercih_aday_ids is not null and coalesce(cardinality(o.tercih_aday_ids), 0) = 0;
  -- Tek adaylı oy (CB, belediye, kurultay, ön seçimler, bağımsız MV): oy iade edilir.
  with d as (delete from oyun.oylar o where o.secim_id = a.secim_id and o.aday_id = a.id returning o.secmen)
  insert into oyun.bildirimler(user_id, zaman, metin)
  select d.secmen, t, format('Oy verdiğin %s, %s adaylığından çekildi. Oyun iade edildi; sandık kapanmadan yeniden oy kullanabilirsin.', ad, p_baslik)
    from d;
  get diagnostics m = row_count;
  delete from oyun.adaylar where id = a.id;
  return n + m;
end $$;
revoke all on function oyun.aday_kaydi_cek(bigint, text, timestamptz) from public, anon, authenticated;

-- ---------------------------------------------------------------------
-- Seçim adaylıkları (MV, CB, CB 2. tur, belediye, kurultay/genel başkanlık, ön seçimler, ara seçim)
-- ---------------------------------------------------------------------
create or replace function public.adaylik_geri_cek(p_secim bigint)
returns jsonb language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $function$
declare
  p oyun.profiller := oyun.profilim();
  t timestamptz := oyun.simdi();
  s oyun.secimler;
  a oyun.adaylar;
  r record;
  gorev text;
  son timestamptz;
  bas timestamptz;
  iade int := 0;
  oylamada boolean;
  ara_n int := 0;
begin
  if p.id is null or auth.uid() is distinct from p.id then
    raise exception 'Adaylıktan çekilmek için kendi hesabınla giriş yapmalısın.';
  end if;
  select * into s from oyun.secimler where id = p_secim;
  if s.id is null then raise exception 'Seçim bulunamadı.'; end if;

  gorev := case
    when s.tur in ('mv', 'mv_on', 'mv_ara') then 'milletvekilliği'
    when s.tur in ('cb', 'cb_on', 'cb2') then 'cumhurbaşkanlığı'
    when s.tur in ('bel', 'bel_on') then 'belediye başkanlığı'
    when s.tur = 'kurultay' then 'genel başkanlık'
    else 'seçim' end;

  -- Çekilme penceresi: sandık kapanana kadar. Kesinleşmiş MV parti listesinde asıl genel seçimin sandığı esas.
  if s.tur = 'mv_on' and s.durum <> 'bekliyor' then
    select min(m.oy_bit), min(m.oy_bas) into son, bas
      from oyun.secimler m where m.donem = s.donem and m.tur = 'mv' and m.durum = 'bekliyor';
  elsif s.durum = 'bekliyor' then
    son := s.oy_bit; bas := s.oy_bas;
  end if;
  if son is null or t >= son then
    raise exception 'Sandık kapandı ve sayım başladı; bu seçimde artık adaylıktan çekilemezsin. Seçilirsen görevinden istifa edebilirsin.';
  end if;
  oylamada := bas is not null and t >= bas;

  -- Ara seçim başvurusu (liste kesinleşmeden önce yalnız başvuru vardır)
  if s.tur = 'mv_ara' then
    update oyun.ara_mv_basvuru set durum = 'cekildi', neden = 'Aday kendi isteğiyle çekildi', sira = null
     where secim_id = s.id and user_id = p.id and durum = 'aktif';
    get diagnostics ara_n = row_count;
  end if;

  select * into a from oyun.adaylar where secim_id = s.id and user_id = p.id;
  -- Parti listesindeki milletvekili adayı asıl seçim kimliğiyle çekilmek isterse
  if a.id is null and s.tur = 'mv' then
    select b.* into a from oyun.adaylar b join oyun.secimler o on o.id = b.secim_id
     where o.donem = s.donem and o.tur = 'mv_on' and o.durum <> 'bekliyor'
       and b.user_id = p.id and b.parti_id is not null
     limit 1;
  end if;
  if a.id is null and ara_n = 0 then
    raise exception 'Bu seçimde adaylığın yok.';
  end if;

  if a.id is not null then
    if s.tur = 'cb' then
      delete from oyun.cb_kararlar k
       where k.donem = s.donem and k.parti_id = a.parti_id and k.aday = p.id and k.yontem in ('kendisi', 'baskasi');
      update oyun.cb_bagimsiz_kampanya set durum = 'iptal'
       where secim_id = s.id and aday = p.id and durum in ('imza', 'onay');
    end if;
    iade := iade + oyun.aday_kaydi_cek(a.id, gorev, t);
  end if;

  -- Asıl seçimden çekilen, aynı dönemin sürmekte olan ön seçiminden de çekilir.
  if s.tur in ('mv', 'cb') then
    for r in select b.id from oyun.adaylar b join oyun.secimler o on o.id = b.secim_id
              where b.user_id = p.id and o.donem = s.donem
                and o.tur = case s.tur when 'mv' then 'mv_on' else 'cb_on' end
                and o.durum = 'bekliyor' and t < o.oy_bit loop
      iade := iade + oyun.aday_kaydi_cek(r.id, gorev || ' ön seçimi', t);
    end loop;
  end if;

  insert into oyun.aday_cekilme_kayit(kaynak, secim_id, user_id, zaman, iade_oy, oylama_sirasinda)
  values ('secim', s.id, p.id, t, iade, oylamada);

  -- CB 2. tur: Anayasa m.101/5 — boşalan adaylık ilk turdaki sıralamaya göre ikame edilir.
  if s.tur = 'cb2' then
    for r in select a1.user_id, a1.parti_id, a1.basvuru_at, a1.vaat
               from oyun.adaylar a1 join oyun.secimler c1 on c1.id = a1.secim_id
              where c1.tur = 'cb' and c1.donem = s.donem and a1.user_id <> p.id
                and not exists (select 1 from oyun.adaylar x where x.secim_id = s.id and x.user_id = a1.user_id)
                and not exists (select 1 from oyun.aday_cekilme_kayit k where k.secim_id = s.id and k.user_id = a1.user_id)
              order by a1.oy desc nulls last, a1.basvuru_at, a1.id loop
      exit when (select count(*) from oyun.adaylar where secim_id = s.id) >= 2;
      begin
        insert into oyun.adaylar(secim_id, user_id, parti_id, il_id, basvuru_at, vaat)
        values (s.id, r.user_id, r.parti_id, null, r.basvuru_at, r.vaat);
        perform oyun.bildir(r.user_id, format('%s ikinci turdan çekildi. Anayasa m.101 gereği boşalan adaylık ilk turdaki sıralamaya göre sana geçti: Cumhurbaşkanlığı 2. turunda adaysın.', p.kad), t);
        perform oyun.olay('secim', format('Boşalan Cumhurbaşkanlığı 2. tur adaylığı ilk turdaki sıralamaya göre %s adına geçti.', oyun.kad(r.user_id)), null, r.parti_id, t);
      exception when others then
        null;  -- şartı taşımayan sıradaki adaya geçilir
      end;
    end loop;
  end if;

  perform oyun.olay('secim',
    case when oylamada then format('%s, oylama sürerken %s adaylığından kendi isteğiyle çekildi.%s', p.kad, gorev,
           case when iade > 0 then format(' Kendisine verilen %s oy sahiplerine iade edildi.', iade) else '' end)
         else format('%s, %s adaylığından kendi isteğiyle çekildi.', p.kad, gorev) end,
    a.il_id, a.parti_id, t);
  perform oyun.bildir(p.id, format('%s adaylığından çekilmen tamamlandı. Başvuru ücreti iade edilmez.', initcap(gorev)), t);
  if a.parti_id is not null and s.tur <> 'kurultay' then
    perform oyun.bildir(g.gb, format('%s, %s%s adaylığından çekildi.%s', p.kad,
              coalesce((select il.ad || ' ' from oyun.iller il where il.id = a.il_id), ''), gorev,
              case when a.tamamlama then ' (Liste tamamlamasıyla eklenmişti.)' else '' end), t)
      from (select pa.gb from oyun.partiler pa where pa.id = a.parti_id and pa.gb is not null and pa.gb <> p.id) g;
  end if;

  return public.durum();
end
$function$;

create or replace function public.ara_mv_geri_cek()
returns jsonb language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $function$
declare s oyun.secimler := oyun.ara_mv_aktif();
begin
  if s.id is null then raise exception 'Açık bir ara seçim yok.'; end if;
  perform public.adaylik_geri_cek(s.id);
  return public.ara_mv_durum();
end $function$;

create or replace function public.bagimsiz_adaylik_geri_cek(p_on_secim bigint)
returns jsonb language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $function$
declare
  p oyun.profiller := oyun.profilim();
  t timestamptz := oyun.simdi();
  o oyun.secimler;
  h oyun.secimler;
begin
  /*ara_mv_eski_istemci*/
  if exists (select 1 from oyun.secimler x where x.id = p_on_secim and x.tur = 'mv_ara') then
    perform public.ara_mv_geri_cek(); return public.durum();
  end if;
  select * into o from oyun.secimler where id = p_on_secim and tur in ('mv_on', 'bel_on', 'cb_on');
  if o.id is null then raise exception 'Seçim bulunamadı.'; end if;
  select * into h from oyun.secimler where id = oyun.bagimsiz_hedef_secim(o.id);

  /* 07.12.2026 (#1481): partiye katılınca bağımsız adaylık zaten düşer; ekran eski kalırsa hata verme. */
  if h.id is null or not exists (select 1 from oyun.adaylar where secim_id = h.id and user_id = p.id and parti_id is null)
     and not exists (select 1 from oyun.cb_bagimsiz_kampanya where secim_id = h.id and aday = p.id and durum in ('imza', 'onay')) then
    return public.durum();
  end if;
  if h.durum <> 'bekliyor' or t >= h.oy_bit then
    raise exception 'Sandık kapandı; bu bağımsız adaylık artık geri çekilemez.';
  end if;
  update oyun.cb_bagimsiz_kampanya set durum = 'iptal'
   where secim_id = h.id and aday = p.id and durum in ('imza', 'onay');
  if exists (select 1 from oyun.adaylar where secim_id = h.id and user_id = p.id and parti_id is null) then
    perform public.adaylik_geri_cek(h.id);
  end if;
  return public.durum();
end $function$;

-- ---------------------------------------------------------------------
-- Diğer bütün adaylıklar: tek iç işlev. kaynak: secim, meclis, mahkeme, ym_meclis, dernek,
-- baro, il_kongre, sendika, oda, pdk
-- ---------------------------------------------------------------------
create or replace function oyun.adaylik_cekil_ic(u uuid, p_kaynak text, p_secim bigint, p_gorev text default null)
returns void language plpgsql security definer set search_path to '' as $$
declare
  t timestamptz := oyun.simdi();
  ad text := oyun.kad(u);
  c int := 0; iade int := 0; oylamada boolean := false;
  n text;
  s_meclis oyun.meclis_secim; s_mahkeme oyun.mahkeme_toplu_secim; s_ym oyun.mahkeme_meclis_secim;
  s_dernek oyun.sos_dernek_secim; s_baro oyun.baro_secimler; s_kongre oyun.il_kongre;
  s_isen oyun.isen_secim; s_oda oyun.oda_secim; s_pdk oyun.pdk_secim;
  bitti text := 'Sandık kapandı ve sayım başladı; bu seçimde artık adaylıktan çekilemezsin.';
begin
  if u is null then raise exception 'Adaylıktan çekilmek için kendi hesabınla giriş yapmalısın.'; end if;

  if p_kaynak = 'meclis' then
    select * into s_meclis from oyun.meclis_secim where id = p_secim for update;
    n := case p_gorev when 'baskan' then 'TBMM Başkanlığı' when 'bskv' then 'TBMM Başkanvekilliği'
              when 'grup_bskv' then 'grup başkanvekilliği' else 'Meclis görevi' end;
    if s_meclis.id is null or s_meclis.durum not in ('aday', 'oylama') then
      raise exception 'Bu Meclis seçimi sona erdi; artık çekilemezsin.';
    end if;
    if s_meclis.durum = 'aday' then
      delete from oyun.meclis_aday where secim_id = p_secim and user_id = u and gorev = p_gorev and not elendi;
      get diagnostics c = row_count;
    else
      oylamada := true;
      update oyun.meclis_aday set elendi = true where secim_id = p_secim and user_id = u and gorev = p_gorev and not elendi;
      get diagnostics c = row_count;
      if c = 1 then
        with d as (delete from oyun.meclis_oy where secim_id = p_secim and tur_no = s_meclis.tur_no and gorev = p_gorev and aday = u returning secmen)
        insert into oyun.bildirimler(user_id, zaman, metin)
        select d.secmen, t, format('Oy verdiğin %s, %s adaylığından çekildi. Bu turdaki oyun iade edildi; tur kapanmadan yeniden oy kullanabilirsin.', ad, n) from d;
        get diagnostics iade = row_count;
      end if;
    end if;

  elsif p_kaynak = 'mahkeme' then
    select * into s_mahkeme from oyun.mahkeme_toplu_secim where id = p_secim for update;
    n := 'Yüksek Mahkeme üyeliği';
    if s_mahkeme.id is null or s_mahkeme.durum not in ('aday', 'oylama') or (s_mahkeme.oy_bit is not null and t >= s_mahkeme.oy_bit) then
      raise exception '%', bitti;
    end if;
    oylamada := s_mahkeme.durum = 'oylama';
    delete from oyun.mahkeme_toplu_aday where secim_id = p_secim and user_id = u;
    get diagnostics c = row_count;
    if c = 1 then
      with d as (delete from oyun.mahkeme_toplu_oy where secim_id = p_secim and aday = u returning vekil)
      insert into oyun.bildirimler(user_id, zaman, metin)
      select d.vekil, t, format('Oy verdiğin %s, %s adaylığından çekildi. Oyun iade edildi; sandık kapanmadan yeniden oy kullanabilirsin.', ad, n) from d;
      get diagnostics iade = row_count;
    end if;

  elsif p_kaynak = 'ym_meclis' then
    select * into s_ym from oyun.mahkeme_meclis_secim where id = p_secim for update;
    n := 'Yüksek Mahkeme Meclis üyeliği';
    if s_ym.id is null or s_ym.durum not in ('aday', 'oylama') then raise exception '%', bitti; end if;
    if s_ym.durum = 'aday' then
      delete from oyun.mahkeme_meclis_aday where secim_id = p_secim and aday = u and not elendi;
      get diagnostics c = row_count;
    else
      oylamada := true;
      update oyun.mahkeme_meclis_aday set elendi = true where secim_id = p_secim and aday = u and not elendi;
      get diagnostics c = row_count;
      if c = 1 then
        with d as (delete from oyun.mahkeme_meclis_tur_oy where secim_id = p_secim and tur_no = s_ym.tur_no and aday = u returning vekil)
        insert into oyun.bildirimler(user_id, zaman, metin)
        select d.vekil, t, format('Oy verdiğin %s, %s adaylığından çekildi. Bu turdaki oyun iade edildi; tur kapanmadan yeniden oy kullanabilirsin.', ad, n) from d;
        get diagnostics iade = row_count;
      end if;
    end if;

  elsif p_kaynak = 'dernek' then
    select * into s_dernek from oyun.sos_dernek_secim where id = p_secim for update;
    n := 'Dernek';
    if s_dernek.id is null or s_dernek.durum <> 'acik' or t >= s_dernek.oy_bit then raise exception '%', bitti; end if;
    oylamada := t >= s_dernek.aday_bit;
    delete from oyun.sos_dernek_aday where secim_id = p_secim and user_id = u and gorev = p_gorev;
    get diagnostics c = row_count;
    if c = 1 then
      with d as (delete from oyun.sos_dernek_oy where secim_id = p_secim and gorev = p_gorev and aday_id = u returning user_id)
      insert into oyun.bildirimler(user_id, zaman, metin)
      select d.user_id, t, format('Oy verdiğin %s, dernek seçiminde adaylığından çekildi. Oyun iade edildi; oylama bitmeden yeniden oy verebilirsin.', ad) from d;
      get diagnostics iade = row_count;
    end if;

  elsif p_kaynak = 'baro' then
    select * into s_baro from oyun.baro_secimler where id = p_secim for update;
    n := 'Baro başkanlığı';
    if s_baro.id is null or s_baro.durum not in ('aday', 'oy') or t >= s_baro.oy_son then raise exception '%', bitti; end if;
    oylamada := s_baro.durum = 'oy' or t >= s_baro.oy_bas;
    update oyun.baro_adaylar set cekildi = true where secim_id = p_secim and user_id = u and not cekildi;
    get diagnostics c = row_count;
    if c = 1 then
      with d as (delete from oyun.baro_oylar where secim_id = p_secim and aday = u returning secmen)
      insert into oyun.bildirimler(user_id, zaman, metin)
      select d.secmen, t, format('Oy verdiğin %s, baro seçiminde adaylığından çekildi. Oyun iade edildi; oylama bitmeden yeniden oy verebilirsin.', ad) from d;
      get diagnostics iade = row_count;
    end if;

  elsif p_kaynak = 'il_kongre' then
    select * into s_kongre from oyun.il_kongre where id = p_secim for update;
    n := 'İl başkanlığı';
    if s_kongre.id is null or s_kongre.durum not in ('aday', 'oy') or (s_kongre.oy_bit is not null and t >= s_kongre.oy_bit) then
      raise exception '%', bitti;
    end if;
    oylamada := s_kongre.durum = 'oy';
    update oyun.il_kongre_aday set cekildi = true where kongre_id = p_secim and user_id = u and not cekildi;
    get diagnostics c = row_count;
    if c = 1 then
      with d as (delete from oyun.il_kongre_oy where kongre_id = p_secim and aday = u returning secmen)
      insert into oyun.bildirimler(user_id, zaman, metin)
      select d.secmen, t, format('Oy verdiğin %s, il kongresinde adaylığından çekildi. Oyun iade edildi; oylama bitmeden yeniden oy verebilirsin.', ad) from d;
      get diagnostics iade = row_count;
    end if;

  elsif p_kaynak = 'sendika' then
    select * into s_isen from oyun.isen_secim where id = p_secim for update;
    n := 'Sendika başkanlığı';
    if s_isen.id is null or s_isen.durum not in ('aday', 'oy') or t >= s_isen.oy_son then raise exception '%', bitti; end if;
    oylamada := s_isen.durum = 'oy';
    update oyun.isen_aday set cekildi = true where secim_id = p_secim and user_id = u and not cekildi;
    get diagnostics c = row_count;
    if c = 1 then
      with d as (delete from oyun.isen_oy where secim_id = p_secim and aday = u returning user_id)
      insert into oyun.bildirimler(user_id, zaman, metin)
      select d.user_id, t, format('Oy verdiğin %s, sendika seçiminde adaylığından çekildi. Oyun iade edildi; oylama bitmeden yeniden oy verebilirsin.', ad) from d;
      get diagnostics iade = row_count;
    end if;

  elsif p_kaynak = 'oda' then
    select * into s_oda from oyun.oda_secim where id = p_secim for update;
    n := 'Ticaret odası başkanlığı';
    if s_oda.id is null or s_oda.durum not in ('aday', 'oy') or t >= s_oda.oy_son then raise exception '%', bitti; end if;
    oylamada := s_oda.durum = 'oy';
    update oyun.oda_aday set cekildi = true where secim_id = p_secim and user_id = u and not cekildi;
    get diagnostics c = row_count;
    if c = 1 then
      with d as (delete from oyun.oda_oy where secim_id = p_secim and aday = u returning oy_veren)
      insert into oyun.bildirimler(user_id, zaman, metin)
      select d.oy_veren, t, format('Şirketinle oy verdiğin %s, ticaret odası seçiminde adaylığından çekildi. Oy iade edildi; oylama bitmeden yeniden oy verebilirsin.', ad)
        from d where d.oy_veren is not null;
      get diagnostics iade = row_count;
    end if;

  elsif p_kaynak = 'pdk' then
    select * into s_pdk from oyun.pdk_secim where id = p_secim for update;
    n := 'Disiplin Kurulu üyeliği';
    if s_pdk.id is null or s_pdk.durum not in ('aday', 'oy') or t >= s_pdk.oy_bit then raise exception '%', bitti; end if;
    oylamada := s_pdk.durum = 'oy';
    delete from oyun.pdk_aday where secim_id = p_secim and user_id = u;
    get diagnostics c = row_count;
    if c = 1 then
      with d as (delete from oyun.pdk_secim_oy where secim_id = p_secim and aday = u returning user_id)
      insert into oyun.bildirimler(user_id, zaman, metin)
      select d.user_id, t, format('Oy verdiğin %s, Disiplin Kurulu seçiminde adaylığından çekildi. Oyun iade edildi; oylama bitmeden yeniden oy verebilirsin.', ad) from d;
      get diagnostics iade = row_count;
    end if;

  else
    raise exception 'Geçersiz adaylık türü.';
  end if;

  if coalesce(c, 0) <> 1 then
    raise exception 'Bu seçimde geri çekilebileceğin bir adaylığın bulunamadı.';
  end if;
  insert into oyun.aday_cekilme_kayit(kaynak, secim_id, user_id, zaman, iade_oy, oylama_sirasinda)
  values (p_kaynak, p_secim, u, t, iade, oylamada);
  if p_kaynak in ('meclis', 'mahkeme', 'ym_meclis') then
    perform oyun.olay('secim',
      format('%s, %s%s adaylığından kendi isteğiyle çekildi.', ad, case when oylamada then 'oylama sürerken ' else '' end, n), null, null, t);
  end if;
  perform oyun.bildir(u, n || ' adaylığından çekildin.' || case when iade > 0 then format(' Sana verilen %s oy sahiplerine iade edildi.', iade) else '' end, t);
end $$;
revoke all on function oyun.adaylik_cekil_ic(uuid, text, bigint, text) from public, anon, authenticated;

create or replace function public.adaylik_vazgec(p_kaynak text, p_secim bigint, p_gorev text default null)
returns jsonb language plpgsql security definer set search_path to '' as $function$
declare u uuid := auth.uid();
begin
  if u is null or not exists (select 1 from oyun.profiller where id = u and not yasakli) then
    raise exception 'Adaylıktan çekilmek için kendi hesabınla giriş yapmalısın.';
  end if;
  if p_kaynak = 'secim' then
    perform public.adaylik_geri_cek(p_secim);
  else
    perform oyun.adaylik_cekil_ic(u, p_kaynak, p_secim, p_gorev);
  end if;
  return public.adayliklarim();
end;
$function$;

-- Eski düğmeler de aynı kurala bağlanır (imzalar ve dönüşler aynı).
create or replace function public.baro_adaylik_cekil()
returns jsonb language plpgsql security definer set search_path to '' as $function$
declare u uuid := auth.uid(); sid bigint;
begin
  select s.id into sid from oyun.baro_secimler s join oyun.baro_adaylar a on a.secim_id = s.id
   where a.user_id = u and not a.cekildi and s.durum in ('aday', 'oy') order by s.id desc limit 1;
  if sid is null then raise exception 'Açık bir baro seçiminde adaylığın yok.'; end if;
  perform oyun.adaylik_cekil_ic(u, 'baro', sid, null);
  return jsonb_build_object('tamam', true);
end $function$;

create or replace function public.il_kongre_cekil(p_kongre bigint)
returns jsonb language plpgsql security definer set search_path to '' as $function$
declare u uuid := auth.uid(); k oyun.il_kongre;
begin
  select * into k from oyun.il_kongre where id = p_kongre;
  if k.id is null then raise exception 'Kongre bulunamadı.'; end if;
  perform oyun.adaylik_cekil_ic(u, 'il_kongre', p_kongre, null);
  return public.il_teskilat_detay(k.parti_id, k.il_id);
end $function$;

create or replace function public.isen_aday_cekil()
returns jsonb language plpgsql security definer set search_path to '' as $function$
declare u uuid := auth.uid(); m oyun.isen_uye; sid bigint;
begin
  select * into m from oyun.isen_uye where user_id = u;
  if m.user_id is null then raise exception 'Bir sendikaya üye değilsin.'; end if;
  select sc.id into sid from oyun.isen_secim sc join oyun.isen_aday a on a.secim_id = sc.id
   where sc.sendika_id = m.sendika_id and sc.durum in ('aday', 'oy') and a.user_id = u and not a.cekildi
   order by sc.id desc limit 1;
  if sid is null then raise exception 'Açık bir seçimde adaylığın yok.'; end if;
  perform oyun.adaylik_cekil_ic(u, 'sendika', sid, null);
  return public.isen_detay(m.sendika_id);
end $function$;

create or replace function public.oda_aday_cekil(p_il integer)
returns jsonb language plpgsql security definer set search_path to '' as $function$
declare u uuid := auth.uid(); s oyun.oda_secim;
begin
  select * into s from oyun.oda_secim where il_id = p_il::smallint and durum in ('aday', 'oy') order by id desc limit 1;
  if s.id is null then raise exception 'Açık seçim yok.'; end if;
  perform oyun.adaylik_cekil_ic(u, 'oda', s.id, null);
  return public.oda_panel(s.il_id);
end $function$;

create or replace function public.pdk_aday_cekil()
returns jsonb language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $function$
declare p oyun.profiller := oyun.profilim(); sid bigint;
begin
  select s.id into sid from oyun.pdk_secim s join oyun.pdk_aday a on a.secim_id = s.id
   where s.parti_id = p.parti_id and s.durum in ('aday', 'oy') and a.user_id = p.id order by s.id desc limit 1;
  if sid is not null then
    perform oyun.adaylik_cekil_ic(p.id, 'pdk', sid, null);
  end if;
  return public.pdk_panel(p.parti_id);
end $function$;

-- ---------------------------------------------------------------------
-- Adaylıklarım: oyuncunun SÜREN bütün adaylıkları (sandık kapanana kadar), tek listede.
-- Yük kalkanı 2 bu işlevi sarar (asıl gövde oyun.adayliklarim_asil olur); bakım 5 dk içinde yeniden sarar.
-- ---------------------------------------------------------------------
create or replace function public.adayliklarim()
returns jsonb language sql stable security definer set search_path to '' as $function$
SELECT COALESCE(jsonb_agg(jsonb_build_object(
 'kaynak', x.kaynak, 'id', x.id, 'gorev', x.gorev,
 'baslik', x.baslik, 'aciklama', x.aciklama,
 'son_tarih', x.son_tarih, 'oylama', x.oylama
) ORDER BY x.son_tarih, x.baslik, x.id), '[]'::jsonb)
FROM (
  -- Seçim adaylıkları (MV, CB, belediye, kurultay, ön seçimler, ara seçim)
  SELECT 'secim'::text kaynak, s.id, s.tur::text gorev,
    CASE s.tur
      WHEN 'mv' THEN 'Milletvekilliği'
      WHEN 'mv_on' THEN 'Milletvekilliği ön seçimi'
      WHEN 'mv_ara' THEN 'Milletvekilliği ara seçimi'
      WHEN 'cb' THEN 'Cumhurbaşkanlığı'
      WHEN 'cb_on' THEN 'Cumhurbaşkanlığı ön seçimi'
      WHEN 'cb2' THEN 'Cumhurbaşkanlığı 2. tur'
      WHEN 'bel' THEN 'Belediye başkanlığı'
      WHEN 'bel_on' THEN 'Belediye başkanlığı ön seçimi'
      WHEN 'kurultay' THEN 'Parti kurultayı / genel başkanlık'
      ELSE 'Seçim adaylığı (' || s.tur || ')' END baslik,
    concat_ws(' · ',
      CASE WHEN s.ara THEN 'Ara / erken seçim' ELSE NULL END,
      s.donem,
      (SELECT il.ad FROM oyun.iller il WHERE il.id = COALESCE(a.il_id, s.hedef_il_id)),
      (SELECT pa.ad FROM oyun.partiler pa WHERE pa.id = a.parti_id)
    ) aciklama,
    s.oy_bit son_tarih, oyun.simdi() >= s.oy_bas oylama
  FROM oyun.adaylar a
  JOIN oyun.secimler s ON s.id = a.secim_id
  WHERE a.user_id = auth.uid() AND s.durum = 'bekliyor' AND oyun.simdi() < s.oy_bit
  UNION ALL
  -- Kesinleşmiş MV parti listesi (ön seçim bitti, genel seçim sandığı kapanmadı)
  SELECT 'secim'::text, s.id, 'mv_on'::text, 'Milletvekilliği (parti listesi)',
    concat_ws(' · ', CASE WHEN m.ara THEN 'Ara / erken seçim' ELSE NULL END, s.donem,
      (SELECT il.ad FROM oyun.iller il WHERE il.id = a.il_id),
      (SELECT pa.ad FROM oyun.partiler pa WHERE pa.id = a.parti_id),
      CASE WHEN a.sira IS NOT NULL THEN a.sira || '. sıra' ELSE NULL END),
    m.oy_bit, oyun.simdi() >= m.oy_bas
  FROM oyun.adaylar a
  JOIN oyun.secimler s ON s.id = a.secim_id AND s.tur = 'mv_on' AND s.durum <> 'bekliyor'
  JOIN LATERAL (SELECT min(x.oy_bas) oy_bas, min(x.oy_bit) oy_bit, bool_or(x.ara) ara FROM oyun.secimler x
                 WHERE x.donem = s.donem AND x.tur = 'mv' AND x.durum = 'bekliyor') m ON m.oy_bit IS NOT NULL
  WHERE a.user_id = auth.uid() AND a.parti_id IS NOT NULL AND oyun.simdi() < m.oy_bit
  UNION ALL
  -- Ara seçim başvurusu (liste henüz kesinleşmedi)
  SELECT 'secim'::text, s.id, 'mv_ara'::text, 'Milletvekilliği ara seçimi başvurusu',
    concat_ws(' · ', s.donem, (SELECT il.ad FROM oyun.iller il WHERE il.id = b.il_id),
      (SELECT pa.ad FROM oyun.partiler pa WHERE pa.id = b.parti_id)),
    s.oy_bit, oyun.simdi() >= s.oy_bas
  FROM oyun.ara_mv_basvuru b
  JOIN oyun.secimler s ON s.id = b.secim_id
  WHERE b.user_id = auth.uid() AND b.durum = 'aktif' AND s.durum = 'bekliyor' AND oyun.simdi() < s.oy_bit
    AND NOT EXISTS (SELECT 1 FROM oyun.adaylar a WHERE a.secim_id = s.id AND a.user_id = b.user_id)
  UNION ALL
  SELECT 'meclis'::text, s.id, a.gorev,
    CASE a.gorev WHEN 'baskan' THEN 'TBMM Başkanlığı'
      WHEN 'bskv' THEN 'TBMM Başkanvekilliği'
      WHEN 'grup_bskv' THEN 'Parti grup başkanvekilliği'
      ELSE 'Meclis görevi (' || a.gorev || ')' END,
    CASE WHEN s.tur = 'grup' THEN coalesce((SELECT pa.ad FROM oyun.partiler pa WHERE pa.id = s.parti_id), 'Parti grubu')
      ELSE 'TBMM seçimleri' END
      || CASE WHEN s.durum = 'oylama' THEN ' · ' || s.tur_no || '. tur' ELSE '' END,
    CASE WHEN s.durum = 'oylama' THEN s.tur_bit ELSE s.aday_bit END, s.durum = 'oylama'
  FROM oyun.meclis_aday a
  JOIN oyun.meclis_secim s ON s.id = a.secim_id
  WHERE a.user_id = auth.uid() AND NOT a.elendi AND s.durum IN ('aday', 'oylama')
  UNION ALL
  SELECT 'mahkeme'::text, s.id, 'yargic'::text, 'Yüksek Mahkeme üyeliği', 'Yüksek yargıç seçimi',
    coalesce(s.oy_bit, s.aday_bit), s.durum = 'oylama'
  FROM oyun.mahkeme_toplu_aday a
  JOIN oyun.mahkeme_toplu_secim s ON s.id = a.secim_id
  WHERE a.user_id = auth.uid() AND s.durum IN ('aday', 'oylama') AND oyun.simdi() < coalesce(s.oy_bit, 'infinity')
  UNION ALL
  SELECT 'ym_meclis'::text, s.id, 'yargic'::text, 'Yüksek Mahkeme Meclis üyeliği',
    'TBMM Genel Kurulu seçimi' || CASE WHEN s.durum = 'oylama' THEN ' · ' || s.tur_no || '. tur' ELSE '' END,
    CASE WHEN s.durum = 'oylama' THEN s.tur_bit ELSE s.aday_bit END, s.durum = 'oylama'
  FROM oyun.mahkeme_meclis_aday a
  JOIN oyun.mahkeme_meclis_secim s ON s.id = a.secim_id
  WHERE a.aday = auth.uid() AND NOT a.elendi AND s.durum IN ('aday', 'oylama')
  UNION ALL
  SELECT 'dernek'::text, s.id, a.gorev,
    CASE a.gorev WHEN 'baskan' THEN 'Dernek başkanlığı'
      WHEN 'yonetim' THEN 'Dernek yönetim kurulu' ELSE 'Dernek adaylığı' END,
    d.ad, s.oy_bit, oyun.simdi() >= s.aday_bit
  FROM oyun.sos_dernek_aday a
  JOIN oyun.sos_dernek_secim s ON s.id = a.secim_id
  JOIN oyun.dernekler d ON d.id = s.dernek_id
  WHERE a.user_id = auth.uid() AND s.durum = 'acik' AND oyun.simdi() < s.oy_bit
  UNION ALL
  SELECT 'baro'::text, s.id, 'baro'::text, 'Baro başkanlığı', 'Baro seçimi · ' || s.donem, s.oy_son,
    s.durum = 'oy' OR oyun.simdi() >= s.oy_bas
  FROM oyun.baro_adaylar a
  JOIN oyun.baro_secimler s ON s.id = a.secim_id
  WHERE a.user_id = auth.uid() AND NOT a.cekildi AND s.durum IN ('aday', 'oy') AND oyun.simdi() < s.oy_son
  UNION ALL
  SELECT 'il_kongre'::text, k.id, 'il_baskan'::text, 'İl başkanlığı (il kongresi)',
    concat_ws(' · ', (SELECT pa.ad FROM oyun.partiler pa WHERE pa.id = k.parti_id), (SELECT il.ad FROM oyun.iller il WHERE il.id = k.il_id)),
    coalesce(k.oy_bit, k.aday_bit), k.durum = 'oy'
  FROM oyun.il_kongre_aday a
  JOIN oyun.il_kongre k ON k.id = a.kongre_id
  WHERE a.user_id = auth.uid() AND NOT a.cekildi AND k.durum IN ('aday', 'oy') AND oyun.simdi() < coalesce(k.oy_bit, 'infinity')
  UNION ALL
  SELECT 'sendika'::text, s.id, 'baskan'::text, 'Sendika başkanlığı',
    coalesce((SELECT i.ad FROM oyun.isen i WHERE i.id = s.sendika_id), 'İşçi sendikası'), s.oy_son, s.durum = 'oy'
  FROM oyun.isen_aday a
  JOIN oyun.isen_secim s ON s.id = a.secim_id
  WHERE a.user_id = auth.uid() AND NOT a.cekildi AND s.durum IN ('aday', 'oy') AND oyun.simdi() < s.oy_son
  UNION ALL
  SELECT 'oda'::text, s.id, 'baskan'::text, 'Ticaret odası başkanlığı',
    coalesce((SELECT il.ad FROM oyun.iller il WHERE il.id = s.il_id), '') || ' Ticaret Odası', s.oy_son, s.durum = 'oy'
  FROM oyun.oda_aday a
  JOIN oyun.oda_secim s ON s.id = a.secim_id
  WHERE a.user_id = auth.uid() AND NOT a.cekildi AND s.durum IN ('aday', 'oy') AND oyun.simdi() < s.oy_son
  UNION ALL
  SELECT 'pdk'::text, s.id, 'uye'::text, 'Disiplin Kurulu üyeliği',
    coalesce((SELECT pa.ad FROM oyun.partiler pa WHERE pa.id = s.parti_id), 'Parti'), s.oy_bit, s.durum = 'oy'
  FROM oyun.pdk_aday a
  JOIN oyun.pdk_secim s ON s.id = a.secim_id
  WHERE a.user_id = auth.uid() AND s.durum IN ('aday', 'oy') AND oyun.simdi() < s.oy_bit
) x;
$function$;

-- ---------------------------------------------------------------------
-- Vali havuzu: görevdeki vali de "Havuzdan çık" ile görevini bırakıp tek adımda çıkar.
-- ---------------------------------------------------------------------
create or replace function public.vali_havuz_cik()
returns jsonb language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); gorevde boolean;
begin
  if p.id is null then raise exception 'Önce giriş yapmalısın.'; end if;
  if not exists (select 1 from oyun.vali_havuz where user_id = p.id and durum = 'aday') then
    raise exception 'Vali havuzunda değilsin.';
  end if;
  gorevde := (oyun.vali_atama(p.id)).id is not null;
  if gorevde then
    perform public.vali_istifa();
  end if;
  update oyun.vali_havuz set durum = 'ayrildi', cikis = t where user_id = p.id and durum = 'aday';
  update oyun.icisleri_atama set durum = 'red', cevap_at = t where tur = 'vali' and hedef = p.id and durum = 'teklif';
  perform oyun.vali_kayit(p.id, 'havuz_cikis', null, null,
    case when gorevde then 'Valilik görevini bırakıp vali havuzundan kendi isteğiyle çıktı'
         else 'Vali havuzundan kendi isteğiyle çıktı' end);
  perform oyun.bildir(p.id, case when gorevde
    then 'Valilik görevinden ayrıldın ve vali havuzundan çıktın. Sınava yeniden girmeden dilediğinde havuza dönebilirsin.'
    else 'Vali havuzundan çıktın. Sınava yeniden girmeden dilediğinde havuza dönebilirsin.' end, t);
  return public.vali_durum();
end $function$;
