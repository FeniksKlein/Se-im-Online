-- =====================================================================
--  09.12.2026 · SİNEMA VE DİZİ SEKTÖRÜ — EKOSİSTEM VE BÜYÜME YATIRIMLARI (zz_20261209_sinema_sektoru.sql'den SONRA)
--  Ercan: "Şirketi kurdum, para kendiliğinden geldi olmasın; sektörler birbirine bağlı bir ekosistem olsun."
--  1) NPC kısa yolları kapalı: ithal film yok, sinemasız illerden yapımcıya pay yok. Yapımcı ancak oyuncu sinemaları ve
--     yayın platformları üzerinden, sinema ancak oyuncu filmleriyle, platform ancak oyuncu filmlerinin lisansıyla kazanır.
--  2) Büyüme yatırımları (işletme kasasından, geri alınmaz, kuruluş bedeline eklenir):
--     sinema → yeni salon, koltuk kapasitesi; yapım → aynı anda çekim için yeni ekip; platform → sunucu kapasitesi.
--  3) Platformun abonesi sunucu kapasitesini geçemez; her sunucu bloğunun günlük gideri vardır.
--  4) Sektör, oyuncuların çoğu bu ekranların olduğu sürüme geçince kendiliğinden açılır.
-- =====================================================================
alter table oyun.sn_isletme add column if not exists koltuk int not null default 0;
alter table oyun.sn_isletme add column if not exists yapim_hat int not null default 1;
alter table oyun.sn_isletme add column if not exists sunucu numeric not null default 0;
alter table oyun.sn_ayar add column if not exists oto_ac boolean not null default true;
alter table oyun.sn_ayar add column if not exists oto_oran numeric not null default 0.6;
alter table oyun.sn_ayar add column if not exists min_surum text not null default '2026.12.09-7';

update oyun.sn_ayar set p = p || '{"npc_kapsama":0,"ithal_acik":0,
 "salon_bedel":0.6,"salon_azami":6,"koltuk_bedel":0.25,"koltuk_adim":300,"koltuk_azami":4,
 "ekip_bedel":1,"ekip_azami":4,"ekip_gider":0.5,
 "sunucu_bedel":0.3,"sunucu_blok":50000,"sunucu_gider":0.004,"gider_platform":0.01}'::jsonb;

create or replace function oyun.sn_gunluk_gider(i oyun.sn_isletme) returns numeric language sql stable set search_path='' as $f$
  select round(case i.tur
    when 'sinema' then i.bedel * oyun.sn_p('gider_sinema_oran')
    when 'yapim' then oyun.sn_e() * oyun.sn_p('gider_yapim') * (1 + oyun.sn_p('ekip_gider') * (i.yapim_hat - 1))
    when 'platform' then oyun.sn_e() * (oyun.sn_p('gider_platform') + oyun.sn_p('sunucu_gider') * i.sunucu / oyun.sn_p('sunucu_blok'))
    else oyun.sn_e() * oyun.sn_p('gider_' || i.tur) end) $f$;

-- Büyüme yatırımları: yalnız yönetici, işletme kasasından; tutar kuruluş bedeline eklenir (sinemada günlük gider de büyür).
create or replace function oyun.sn_yatirim_islem(u uuid, p_islem text, p_veri jsonb) returns jsonb language plpgsql set search_path='' as $f$
declare t timestamptz := oyun.simdi(); i oyun.sn_isletme; x numeric; n int;
begin
  if p_islem = 'salon_ac' then
    i := oyun.sn_isletmem((p_veri ->> 'isletme')::bigint, u, 'sinema');
    select count(*) into n from oyun.sn_salon where isletme_id = i.id;
    if n >= oyun.sn_p('salon_azami') then raise exception 'Bir sinemada en çok % salon olabilir.', oyun.sn_p('salon_azami'); end if;
    x := oyun.sn_yuvarla(oyun.sn_e() * oyun.sn_p('salon_bedel'));
    perform oyun.sn_kasa(i.id, -x, format('%s. salon açıldı', n + 1), t);
    insert into oyun.sn_salon(isletme_id, no) values (i.id, n + 1);
  elsif p_islem = 'koltuk_artir' then
    i := oyun.sn_isletmem((p_veri ->> 'isletme')::bigint, u, 'sinema');
    if i.koltuk >= oyun.sn_p('koltuk_azami') then raise exception 'Koltuk kapasitesi en üst düzeyde.'; end if;
    x := oyun.sn_yuvarla(oyun.sn_e() * oyun.sn_p('koltuk_bedel'));
    perform oyun.sn_kasa(i.id, -x, format('Koltuk kapasitesi artırıldı (salon başına +%s seyirci)', oyun.sn_p('koltuk_adim')), t);
    update oyun.sn_isletme set koltuk = koltuk + 1 where id = i.id;
  elsif p_islem = 'ekip_kur' then
    i := oyun.sn_isletmem((p_veri ->> 'isletme')::bigint, u, 'yapim');
    if i.yapim_hat >= oyun.sn_p('ekip_azami') then raise exception 'Bir yapım şirketinde en çok % çekim ekibi olabilir.', oyun.sn_p('ekip_azami'); end if;
    x := oyun.sn_yuvarla(oyun.sn_e() * oyun.sn_p('ekip_bedel'));
    perform oyun.sn_kasa(i.id, -x, format('%s. çekim ekibi kuruldu', i.yapim_hat + 1), t);
    update oyun.sn_isletme set yapim_hat = yapim_hat + 1 where id = i.id;
  elsif p_islem = 'sunucu_al' then
    i := oyun.sn_isletmem((p_veri ->> 'isletme')::bigint, u, 'platform');
    x := oyun.sn_yuvarla(oyun.sn_e() * oyun.sn_p('sunucu_bedel'));
    perform oyun.sn_kasa(i.id, -x, format('Sunucu kapasitesi +%s abone', oyun.tl(oyun.sn_p('sunucu_blok'))), t);
    update oyun.sn_isletme set sunucu = sunucu + oyun.sn_p('sunucu_blok') where id = i.id;
  else raise exception 'Geçersiz işlem.';
  end if;
  update oyun.sn_isletme set bedel = bedel + x where id = i.id;
  return jsonb_build_object('tamam', true, 'tutar', x);
end $f$;

-- Var olan işlevlere yamalar (işaret: /*EKO1*/)
select oyun.fn_yama('oyun.sn_kurulus_katil(uuid,bigint,numeric)'::regprocedure, '/*EKO1*/', array[
  $a$values (iid, 1), (iid, 2), (iid, 3); end if;$a$,
  $b$values (iid, 1), (iid, 2); end if; /*EKO1*/
  if k.tur = 'platform' then update oyun.sn_isletme set sunucu = oyun.sn_p('sunucu_blok') where id = iid; end if;$b$]);
select oyun.fn_yama('oyun.sn_yapim_islem(uuid,text,jsonb)'::regprocedure, '/*EKO1*/', array[
  $a$durum in ('kadro','cekim')) >= 2 then raise exception 'Aynı anda en çok 2 yapım hazırlayabilirsin.'; end if;$a$,
  $b$durum in ('kadro','cekim')) >= i.yapim_hat /*EKO1*/ then raise exception 'Aynı anda en çok % yapım hazırlayabilirsin. Daha fazlası için yeni çekim ekibi kur.', i.yapim_hat; end if;$b$]);
select oyun.fn_yama('oyun.sn_salon_tahmin(bigint,integer,bigint,boolean,numeric,timestamptz)'::regprocedure, '/*EKO1*/', array[
  $a$return least(oyun.sn_p('salon_kap'), oyun.sn_il_seyirci(i.il_id)$a$,
  $b$return least(oyun.sn_p('salon_kap') + i.koltuk * oyun.sn_p('koltuk_adim') /*EKO1*/, oyun.sn_il_seyirci(i.il_id)$b$]);
select oyun.fn_yama('oyun.sn_sinema_islem(uuid,text,jsonb)'::regprocedure, '/*EKO1*/', array[
  $a$  if p_islem = 'fiyat' then$a$,
  $b$  if ith and oyun.sn_p('ithal_acik') = 0 then raise exception 'Salonlarda yalnız yapım şirketlerinin vizyondaki filmleri gösterilir.'; end if; /*EKO1*/
  if p_islem = 'fiyat' then$b$,
  $a$'kapasite', oyun.sn_p('salon_kap'), 'kesin', false$a$,
  $b$'kapasite', oyun.sn_p('salon_kap') + i.koltuk * oyun.sn_p('koltuk_adim'), 'kesin', false$b$]);
select oyun.fn_yama('oyun.sn_gun_kapat(date)'::regprocedure, '/*EKO1*/', array[
  $a$select x.isletme_id, x.no, x.bilet, j.il_id, g2.id film_id, g2.isletme_id yapim_id,$a$,
  $b$select x.isletme_id, x.no, x.bilet, j.il_id, j.koltuk /*EKO1*/, g2.id film_id, g2.isletme_id yapim_id,$b$,
  $a$floor(least(oyun.sn_p('salon_kap'), oyun.sn_il_seyirci(s.il_id)$a$,
  $b$floor(least(oyun.sn_p('salon_kap') + s.koltuk * oyun.sn_p('koltuk_adim'), oyun.sn_il_seyirci(s.il_id)$b$,
  $a$    yeni := greatest(0, round(ri.abone + (hedef - ri.abone) * oyun.sn_p('plat_hiz')));$a$,
  $b$    yeni := greatest(0, round(ri.abone + (hedef - ri.abone) * oyun.sn_p('plat_hiz')));
    if yeni > ri.sunucu then
      yeni := ri.sunucu;
      perform oyun.bildir(oyun.sn_yonetici(ri.id), format('📺 %s sunucu kapasitesine dayandı (%s abone). Yeni abone almak için sunucu kapasitesi satın al.', ri.ad, oyun.tl(ri.sunucu)), t);
    end if;$b$]);
select oyun.fn_yama('public.sinema_isletme(bigint)'::regprocedure, '/*EKO1*/', array[
  $a$v := v || jsonb_build_object('plato_bedel', oyun.sn_bedel('plato'),$a$,
  $b$v := v || jsonb_build_object('plato_bedel', oyun.sn_bedel('plato'), /*EKO1*/ 'yapim_hat', i.yapim_hat, 'ekip_azami', oyun.sn_p('ekip_azami'), 'ekip_bedel', oyun.sn_yuvarla(oyun.sn_e() * oyun.sn_p('ekip_bedel')),
      'ekip_gider', round(oyun.sn_e() * oyun.sn_p('gider_yapim') * oyun.sn_p('ekip_gider')),$b$,
  $a$'salon_kap', oyun.sn_p('salon_kap'), 'ithal_puan'$a$,
  $b$'salon_kap', oyun.sn_p('salon_kap') + i.koltuk * oyun.sn_p('koltuk_adim'), 'koltuk', i.koltuk, 'koltuk_azami', oyun.sn_p('koltuk_azami'), 'koltuk_adim', oyun.sn_p('koltuk_adim'),
      'koltuk_bedel', oyun.sn_yuvarla(oyun.sn_e() * oyun.sn_p('koltuk_bedel')), 'salon_bedel', oyun.sn_yuvarla(oyun.sn_e() * oyun.sn_p('salon_bedel')), 'salon_azami', oyun.sn_p('salon_azami'),
      'ithal_acik', oyun.sn_p('ithal_acik') > 0, 'ithal_puan'$b$,
  $a$jsonb_build_object('abone', i.abone, 'abone_ucret', i.abone_ucret,$a$,
  $b$jsonb_build_object('abone', i.abone, 'abone_ucret', i.abone_ucret, 'sunucu', i.sunucu, 'sunucu_blok', oyun.sn_p('sunucu_blok'),
      'sunucu_bedel', oyun.sn_yuvarla(oyun.sn_e() * oyun.sn_p('sunucu_bedel')), 'sunucu_gider', round(oyun.sn_e() * oyun.sn_p('sunucu_gider')),$b$]);
select oyun.fn_yama('public.sinema_islem(text,jsonb)'::regprocedure, '/*EKO1*/', array[
  $a$    when p_islem in ('sermaye_koy','kar_dagit') then$a$,
  $b$    when p_islem in ('salon_ac','koltuk_artir','ekip_kur','sunucu_al') then return oyun.sn_yatirim_islem(u, p_islem, v); /*EKO1*/
    when p_islem in ('sermaye_koy','kar_dagit') then$b$]);
-- Kendiliğinden açılış: son 3 günde giren oyuncuların oto_oran kadarı min_surum ve üstündeyse (sy_tick ile aynı ölçü)
select oyun.fn_yama('oyun.sn_tick()'::regprocedure, '/*EKO1*/', array[
  $a$  if not a.aktif then return jsonb_build_object('kapali', true); end if;$a$,
  $b$  if not a.aktif and a.oto_ac then /*EKO1*/
    if (select count(*) filter (where oyun.surum_sayi(s.surum) >= oyun.surum_sayi(a.min_surum))::numeric / nullif(count(*), 0)
          from oyun.istemci_surum s where s.zaman > t - interval '3 days') >= a.oto_oran then
      update oyun.sn_ayar set aktif = true, oto_ac = false returning * into a;
      perform oyun.bildir(p.id, 'Sinema ve Dizi sektörü açıldı: oyuncuların çoğu yeni sürüme geçti.', t) from oyun.profiller p where p.yonetici;
      perform oyun.ajans_yayinla('sinema:acilis', 'ekonomi', 'Sinema ve Dizi sektörü açıldı', 'Yapım şirketleri, sinemalar, cast ajansları ve yayın platformları artık kurulabiliyor.', '', 60, null, null, t);
    end if;
  end if;
  if not a.aktif then return jsonb_build_object('kapali', true); end if;$b$]);

do $yetki$
declare r record;
begin
  for r in select p.oid::regprocedure fn, n.nspname s from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where (n.nspname = 'oyun' and p.proname like 'sn\_%') or (n.nspname = 'public' and p.proname in ('sinema_durum','sinema_isletme','sinema_islem')) loop
    execute format('revoke all on function %s from public, anon, authenticated', r.fn);
    if r.s = 'public' then execute format('grant execute on function %s to authenticated, service_role', r.fn); end if;
  end loop;
end $yetki$;
