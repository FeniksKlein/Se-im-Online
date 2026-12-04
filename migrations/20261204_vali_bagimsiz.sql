-- =====================================================================
--  04.12.2026 · 2026.12.04-9  VALİLER PARTİSİZ (BAĞIMSIZ) VE ADAY OLAMAZ
--  İstek (Ercan): "Oyunda tüm valiler otomatik olarak parti üyeliğinden düşsün, bağımsız olsun."
--  Kararlar (Ercan, 04.12): mevcut valiler oy verme süren ara seçim (22.00'de kapanıyor) bozulmasın diye sandık kapanıp
--  sonuç açıklanınca kendiliğinden düşsün; görevdeki vali aday da olamasın (aday olmak isteyen önce valilikten ayrılır).
--
--  Gerçekte: Anayasa m.68 ve 2820 s. Siyasi Partiler Kanunu m.11 — kamu görevlileri (vali dahil) partiye üye olamaz;
--  2839 s. Kanun m.18 — kamu görevlisi aday olmak için görevinden ayrılır.
--
--  Kurallar:
--   1) Görevdeki vali partiye katılamaz (profil tetikleyicisi; oyun yönetimi dahil herkes için).
--   2) Vali görevi başlayınca (atama aktif olunca) parti üyeliği düşer, bağımsız olur. Partideki görevleri (GB, GBY,
--      teşkilat görevi) ve oy verme henüz başlamamış seçimlerdeki adaylıkları düşer (parti/bağımsız fark etmez).
--      Başvuru harcı iade edilmez (görevi kabul eden adaylıktan çekilmiş sayılır).
--   3) Valinin oy verme başlamış ya da sonucu bekleyen bir seçimde adaylığı varsa sandık bozulmaz: işlem sonuç
--      açıklanınca yapılır (zamanlayıcı 5 dakikada bir). O seçimi kazanıp seçilmiş makama (MV, CB, …) geçen valinin
--      valiliği biter (seçilmek kamu görevini sona erdirir), partisi düşmez.
--   4) Görevdeki vali aday olunca valiliği kendiliğinden biter (mevcut 2839 m.18 kuralı); kapsam ara seçim ve
--      CB ön seçimi/ikinci turu da kapsayacak şekilde genişletildi.
--  Ölçek: zamanlayıcı yalnız görevdeki valileri (en çok 81 satır) tarar; işi olmayanı hemen geçer.
-- =====================================================================

-- 1) Vali partiye katılamaz
create or replace function oyun.tg_vali_parti() returns trigger
language plpgsql set search_path = '' as $$
begin
  if new.parti_id is not null and new.parti_id is distinct from old.parti_id
     and exists (select 1 from oyun.icisleri_atama a where a.hedef = new.id and a.tur = 'vali' and a.durum = 'aktif'
                   and (a.bitis is null or a.bitis > oyun.simdi())) then
    raise exception 'Görevdeki vali siyasi partiye üye olamaz (Anayasa m.68, Siyasi Partiler Kanunu m.11). Partiye katılmak için önce valilikten istifa et (Devlet › Valilik › Makamım).';
  end if;
  return new;
end $$;
create or replace trigger vali_parti before update of parti_id on oyun.profiller for each row execute function oyun.tg_vali_parti();

-- 2–3) Valiyi bağımsız yapar. Dönüş: 'tamam' | 'bekle' (sandığı süren/sonucu bekleyen adaylık) | 'secildi' | 'yok'
create or replace function oyun.vali_bagimsiz_yap(p_atama bigint) returns text
language plpgsql security definer set search_path = '' as $$
declare t timestamptz := oyun.simdi(); x oyun.icisleri_atama; pid bigint; pk text; ilad text; n int := 0; m text;
begin
  select * into x from oyun.icisleri_atama where id = p_atama and tur = 'vali' and durum = 'aktif' and (bitis is null or bitis > t);
  if x.id is null then return 'yok'; end if;
  perform 1 from oyun.profiller where id = x.hedef for update;
  select ad into ilad from oyun.iller where id = x.il_id;

  -- Seçilmiş makama geçtiyse valilik biter, parti üyeliğine dokunulmaz
  select string_agg(distinct mk.tur, ',') into m from oyun.makamlar mk where mk.user_id = x.hedef and mk.bit is null and mk.tur in ('mv','cb','bel');
  if m is not null then
    perform oyun.vali_gorev_bitir(x.id, 'istifa', 'Seçilerek kamu görevinden ayrıldı (seçilmiş makam).', x.hedef);
    perform oyun.bildir(x.hedef, format('Seçildiğin için %s Valiliği görevin sona erdi; seçilmiş görevinle devam ediyorsun.', ilad), t);
    return 'secildi';
  end if;

  -- Sandığı açılmış ya da sonucu bekleyen bir seçimde adaysa sandık bozulmasın: sonra
  if exists (select 1 from oyun.adaylar a join oyun.secimler s on s.id = a.secim_id
              where a.user_id = x.hedef and s.durum = 'bekliyor' and s.oy_bas <= t)
     or exists (select 1 from oyun.adaylar a join oyun.secimler s on s.id = a.secim_id
                  join oyun.secimler mv on mv.tur = 'mv' and mv.donem = s.donem and mv.durum = 'bekliyor'
                 where a.user_id = x.hedef and s.tur = 'mv_on' and mv.oy_bas <= t) then
    return 'bekle';
  end if;

  -- Oy verme başlamamış seçimlerdeki bütün adaylıklar (bağımsız dahil) düşer
  with d as (delete from oyun.adaylar a using oyun.secimler s
              where a.secim_id = s.id and a.user_id = x.hedef and s.durum = 'bekliyor' and t < s.oy_bas returning 1)
  select count(*) into n from d;

  select p.parti_id into pid from oyun.profiller p where p.id = x.hedef;
  if pid is not null then
    select coalesce(kisa, ad) into pk from oyun.partiler where id = pid;
    perform oyun._ayril(x.hedef, t);
    perform oyun.olay('makam', format('%s Valisi %s, kamu görevlisi olarak partisinden (%s) ayrıldı; bağımsız.', ilad, oyun.kad(x.hedef), pk), x.il_id, pid, t);
  end if;
  if pid is not null or n > 0 then
    perform oyun.bildir(x.hedef, format('Valiler partiye üye olamaz ve görevdeyken aday olamaz (Anayasa m.68, 2820 ve 2839 s. Kanunlar). %s%s Valilik görevin sürüyor.',
      case when pid is not null then format('%s üyeliğin ve partideki görevlerin düştü, artık bağımsızsın. ', pk) else '' end,
      case when n > 0 then format('%s seçim adaylığın düştü (başvuru harcı iade edilmez). ', n) else '' end), t);
    return 'tamam';
  end if;
  return 'yok';
end $$;
revoke all on function oyun.vali_bagimsiz_yap(bigint) from public, anon, authenticated;

-- Atama aktif olunca hemen uygula (bekleyen adaylık varsa zamanlayıcı tamamlar)
create or replace function oyun.tg_vali_atama_bagimsiz() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if new.tur = 'vali' and new.durum = 'aktif' and (tg_op = 'INSERT' or old.durum is distinct from new.durum) then
    begin
      perform oyun.vali_bagimsiz_yap(new.id);
    exception when others then
      raise warning 'vali_bagimsiz_yap atama %: % (zamanlayıcı yeniden dener)', new.id, sqlerrm;
    end;
  end if;
  return new;
end $$;
create or replace trigger vali_atama_bagimsiz after insert or update of durum on oyun.icisleri_atama
  for each row execute function oyun.tg_vali_atama_bagimsiz();

-- Zamanlayıcı: partili ya da adaylığı olan görevdeki valiler (mevcutlar dahil)
create or replace function oyun.vali_bagimsiz_tick() returns integer
language plpgsql security definer set search_path = '' as $$
declare r record; n int := 0; s text;
begin
  -- Ercan kararı (04.12): mevcut valiler oy verme süren ara seçim kapanıp sonuç açıklandıktan sonra düşer
  if oyun.simdi() < timestamptz '2026-12-04 22:15:00+03' then return 0; end if;
  for r in select a.id from oyun.icisleri_atama a join oyun.profiller p on p.id = a.hedef
            where a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > oyun.simdi())
              and (p.parti_id is not null
                   or exists (select 1 from oyun.adaylar ad join oyun.secimler se on se.id = ad.secim_id where ad.user_id = a.hedef and se.durum = 'bekliyor')
                   or exists (select 1 from oyun.makamlar mk where mk.user_id = a.hedef and mk.bit is null and mk.tur in ('mv','cb','bel')))
            order by a.id loop
    begin
      s := oyun.vali_bagimsiz_yap(r.id);
      if s in ('tamam','secildi') then n := n + 1; end if;
    exception when others then
      raise warning 'vali_bagimsiz_tick atama %: %', r.id, sqlerrm;
    end;
  end loop;
  return n;
end $$;
revoke all on function oyun.vali_bagimsiz_tick() from public, anon, authenticated;
insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif)
values ('vali_bagimsiz', 'select oyun.vali_bagimsiz_tick()', 5, 2, 84, true)
on conflict (adim) do update set komut = excluded.komut, periyot_dk = excluded.periyot_dk, aktif = true;

-- 4) Aday olan valinin görevi biter: ara seçim, CB ön seçimi ve ikinci tur da kapsamda; süreli atamalar da
do $yama$
declare d text;
begin
  if to_regprocedure('oyun_yonetim.secim_adayligi_kamu_gorev_tg()') is null then return; end if;
  d := pg_get_functiondef('oyun_yonetim.secim_adayligi_kamu_gorev_tg()'::regprocedure);
  if position('VALI_BAGIMSIZ' in d) > 0 then return; end if;
  if position('v_tur NOT IN (''mv_on'',''mv'',''bel_on'',''bel'',''cb'')' in d) = 0 then raise notice 'secim_adayligi_kamu_gorev_tg: yama noktası yok, atlandı'; return; end if;
  d := replace(d, 'v_tur NOT IN (''mv_on'',''mv'',''bel_on'',''bel'',''cb'')',
                  'v_tur NOT IN (''mv_on'',''mv'',''bel_on'',''bel'',''cb'',''cb_on'',''cb2'',''mv_ara'') /* VALI_BAGIMSIZ */');
  d := replace(d, 'AND durum=''aktif'' AND bitis IS NULL FOR UPDATE', 'AND durum=''aktif'' AND (bitis IS NULL OR bitis>t) FOR UPDATE');
  execute d;
end $yama$;
