-- 24.12.2026 · Ercan'ın onayladığı iki öneri ("Yayına al"): Destek #3516 ve #3508.
-- 1) Karara bağlanmamış davada taraf silinmiş ya da 24 saati aşkın süredir kalıcı engelliyse dava düşer, harç davacıya iade edilir.
--    Süreli engelde dava sürer. Parti/bakanlık adına açılan dava davacı kişiye bağlı değildir, sürer.
--    Tazminat davası: davalı engelli ama hesabı duruyorsa sürer (davacının alacağı korunur); hesap silinmişse düşer.
create or replace function oyun.dava_taraf_yok_tick()
returns integer language plpgsql security definer set search_path to '' as $f$
declare t timestamptz := oyun.simdi(); r record; g text; n int := 0;
begin
  if not pg_try_advisory_xact_lock(hashtext('dava_taraf_yok_tick')) then return 0; end if;
  for r in
    select q.* from (
      select d.id, case
          when d.davaci_parti is null and d.davaci_bakanlik is null and oyun.kalici_disarida(d.davaci, 24) then 'davacının'
          when d.davali is not null and oyun.kalici_disarida(d.davali, 24)
               and (d.tur <> 'tazminat' or pl.kad like 'Silinmis\_%') then 'davalının' end kim
        from oyun.adliye_davalar d left join oyun.profiller pl on pl.id = d.davali
       where d.durum = 'acik' and not coalesce(d.bozma_iade, false)) q
     where q.kim is not null order by q.id limit 50
  loop
    begin
      g := format('Karar verilmeden önce %s hesabı silindiği ya da kalıcı olarak kapatıldığı için dava düştü. Harç davacıya iade edildi.', r.kim);
      -- karar_uzatildi=false: düşmede heyet üyeleri "oy kullanmadı" diye üst makama bildirilmesin.
      update oyun.adliye_davalar set durum = 'karar', karar = 'dusme', ilk_karar = 'dusme', karar_at = t, kesin = false,
             karar_uzatildi = false, gerekce = g where id = r.id and durum = 'acik';
      if not found then continue; end if;
      update oyun.baro_adli_yardim set durum = 'iptal', karar_gerekce = 'Dosya düştü', karar_at = now() where dava_id = r.id and durum = 'bekliyor';
      perform oyun.adliye_kesinlestir(r.id, t);
      perform oyun.bildir(d.davaci, format('Adliye #%s: %s', r.id, g), t) from oyun.adliye_davalar d where d.id = r.id;
      perform oyun.olay('adliye', format('Adliye #%s: %s hesabı kapalı olduğu için dava düştü.', r.id, r.kim), null, null, t);
      n := n + 1;
    exception when others then perform oyun.tick_hata_yaz('dava_taraf_yok', sqlerrm, 'dava ' || r.id);
    end;
  end loop;
  return n;
end $f$;
revoke all on function oyun.dava_taraf_yok_tick() from public, anon, authenticated;

-- 2) İnşaat projesinden alınan daireler, aynı ildeki belediye dairesiyle aynı haftalık kirayı getirir (rayicin %1,2'si, %8 vergi).
--    Oyuncu başına en eski 10 daire (satılmayan daire kirasındaki şirket sınırıyla aynı). Haftalık, kendiliğinden yatar.
alter table oyun.eko_bolumler add column if not exists kira_sonraki timestamptz;
alter table oyun.eko_bolumler add column if not exists kira_toplam numeric not null default 0;
create or replace function oyun.daire_haftalik_kira(p_il smallint)
returns numeric language sql stable set search_path to '' as $f$ select round(oyun.yatirim_pazar_fiyat(p_il, 'daire') * .012) $f$;
revoke all on function oyun.daire_haftalik_kira(smallint) from public, anon, authenticated;

create or replace function oyun.tg_daire_kira_sahip()
returns trigger language plpgsql set search_path to '' as $f$
begin
  if new.sahibi is distinct from old.sahibi then
    new.kira_sonraki := case when new.sahibi is not null and new.tur = 'daire' then oyun.simdi() + interval '7 days' end;
    new.kira_toplam := 0;
  end if;
  return new;
end $f$;
drop trigger if exists daire_kira_sahip on oyun.eko_bolumler;
create trigger daire_kira_sahip before update of sahibi on oyun.eko_bolumler for each row execute function oyun.tg_daire_kira_sahip();
-- Mevcut sahipler: alış gününe göre bir sonraki haftalık gün (geriye dönük ödeme yok).
update oyun.eko_bolumler set kira_sonraki = coalesce(satildi, oyun.simdi())
    + (floor(greatest(0, extract(epoch from (oyun.simdi() - coalesce(satildi, oyun.simdi())))) / 604800) + 1) * interval '7 days'
 where tur = 'daire' and sahibi is not null and kira_sonraki is null;
create index if not exists eko_bolumler_kira_sonraki on oyun.eko_bolumler (kira_sonraki) where sahibi is not null and tur = 'daire';

create or replace function oyun.daire_kira_tick()
returns jsonb language plpgsql security definer set search_path to '' as $f$
declare t timestamptz := oyun.simdi(); r record; brut numeric; v numeric; n int := 0; vt numeric := 0;
begin
  if not pg_try_advisory_xact_lock(hashtext('daire_kira_tick')) then return jsonb_build_object('mesgul', true); end if;
  for r in
    select q.* from (
      select b.id, b.sahibi, b.kira_sonraki, y.il_id, y.ad,
             row_number() over (partition by b.sahibi order by b.satildi nulls first, b.id) sira
        from oyun.eko_bolumler b join oyun.eko_yapilar y on y.id = b.yapi_id
       where b.tur = 'daire' and b.sahibi is not null) q
      join oyun.profiller p on p.id = q.sahibi and not coalesce(p.yasakli, false)
     where q.sira <= 10 and q.kira_sonraki <= t order by q.kira_sonraki, q.id limit 500
  loop
    begin
      brut := oyun.daire_haftalik_kira(r.il_id);
      if coalesce(brut, 0) <= 0 then continue; end if;
      v := round(brut * .08);
      update oyun.eko_bolumler set kira_toplam = kira_toplam + brut - v,
             kira_sonraki = case when kira_sonraki < t - interval '7 days' then t + interval '7 days' else kira_sonraki + interval '7 days' end
       where id = r.id and sahibi = r.sahibi and kira_sonraki <= t;
      if not found then continue; end if;
      perform oyun.para_islem(r.sahibi, brut - v, 'kira', format('Daire #%s (%s) haftalık kira, vergi %s ₺', r.id, r.ad, oyun.tl(v)), t, v);
      perform oyun.bildir(r.sahibi, format('🏠 %s projesindeki dairenin haftalık kirası yattı: %s ₺ (vergi düşüldü).', r.ad, oyun.tl(brut - v)), t);
      n := n + 1; vt := vt + v;
    exception when others then perform oyun.tick_hata_yaz('daire_kira', sqlerrm, 'daire ' || r.id);
    end;
  end loop;
  if vt > 0 then update oyun.ulke set hazine = hazine + vt / oyun.pazar_tl_milyar() where id = 1; end if;
  return jsonb_build_object('odenen', n, 'vergi', vt);
end $f$;
revoke all on function oyun.daire_kira_tick() from public, anon, authenticated;

-- Ekranlar
select oyun.yama_tek('public.yatirim_pazar_panel(smallint)'::regprocedure, 'daire_kira_20261224',
  array[$a$'kira',coalesce(b.kira_bedeli,0)$a$],
  array[$b$'kira',case when b.tur='daire' then oyun.daire_haftalik_kira(y.il_id) else coalesce(b.kira_bedeli,0) end /* daire_kira_20261224 */$b$], array[1]);
select oyun.yama_tek('public.eko_emlak_panel(smallint)'::regprocedure, 'daire_kira_20261224',
  array[$a$  'yapi',y.ad,'kirada',exists($a$],
  array[$b$  'haftalik',case when b.tur='daire' then oyun.daire_haftalik_kira(y.il_id) end,'sonraki_kira',b.kira_sonraki,'toplam_kira',b.kira_toplam, /* daire_kira_20261224 */
  'yapi',y.ad,'kirada',exists($b$], array[1]);
select oyun.yama_tek('public.ilan_varliklarim()'::regprocedure, 'daire_kira_20261224',
  array[$a$'kira', bo.kira_bedeli,$a$],
  array[$b$'kira', case when bo.tur = 'daire' then oyun.daire_haftalik_kira(y.il_id) else bo.kira_bedeli end, /* daire_kira_20261224 */$b$], array[1]);
select oyun.yama_tek('oyun.ilan_ozet(bigint,uuid)'::regprocedure, 'daire_kira_20261224',
  array[$a$select bo.tur, concat_ws(' · ', bo.alan_m2 || ' m²', y.ad)$a$],
  array[$b$select bo.tur, concat_ws(' · ', bo.alan_m2 || ' m²', y.ad, case when bo.tur = 'daire' then 'haftalık kira ' || oyun.tl(oyun.daire_haftalik_kira(y.il_id)) || ' ₺' end) /* daire_kira_20261224 */$b$], array[1]);

insert into oyun.zamanlayici_adim(adim, sira, aktif, komut, ofset_dk, periyot_dk)
select x.* from (values ('dava_taraf_yok', 76, true, 'select oyun.dava_taraf_yok_tick()', 3, 10), ('daire_kira', 152, true, 'select oyun.daire_kira_tick()', 34, 60)) x(adim, sira, aktif, komut, ofset_dk, periyot_dk)
 where not exists (select 1 from oyun.zamanlayici_adim z where z.adim = x.adim);
