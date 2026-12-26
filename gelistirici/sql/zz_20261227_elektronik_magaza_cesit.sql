-- HAZIRLIK (Ercan onayı bekliyor) · Elektronik Mağazası: 4 yeni ürün + kullanılamayan günlük kâr hakkının ertesi güne devri
-- Günlük kâr sınırı DEĞİŞMEZ. Devir yalnız bir önceki günün boş kalan kısmıdır (birikmez). Kodlar 'elektronik'ten SONRA
-- sıralanmalı: npc_sube_ilk_stok_esitle ilk ürünü alfabetik seçer. Yerli tedarik ve fabrikalar 'elektronik' ürününde kalır.
insert into oyun.npc_urun_katalog(kod, sektor, ad, alis_ref, satis_ref, gunluk_talep) values
  ('tek_ev_aleti', 'elektronik_magaza', 'Küçük ev aleti (adet)', 2000, 2550, 40),
  ('tek_laptop',   'elektronik_magaza', 'Dizüstü bilgisayar (adet)', 26000, 32500, 4),
  ('tek_telefon',  'elektronik_magaza', 'Cep telefonu (adet)', 17000, 21400, 8),
  ('tek_tv',       'elektronik_magaza', 'Televizyon (adet)', 15000, 19000, 5)
on conflict (kod) do update set ad = excluded.ad, alis_ref = excluded.alis_ref, satis_ref = excluded.satis_ref, gunluk_talep = excluded.gunluk_talep;

do $yama$
declare y jsonb; f text;
begin
  for y in select * from jsonb_array_elements(jsonb_build_array(
    jsonb_build_array('oyun', 'npc_isletme_tick',
      $a$  select coalesce((select m.marj from oyun.npc_marj_gun m where m.sirket_id=s.id and m.gun=v_gun),0) into v_marj;$a$,
      $a$  if s.sektor='elektronik_magaza' and exists(select 1 from oyun.sirketler where id=s.id and (kurulus at time zone 'Europe/Istanbul')::date<v_gun) then
    /* KAR_HAKKI_DEVIR_20261227 */
    v_tavan:=v_tavan+greatest(0,v_tavan-coalesce((select m.marj from oyun.npc_marj_gun m where m.sirket_id=s.id and m.gun=v_gun-1),0));
  end if;
  select coalesce((select m.marj from oyun.npc_marj_gun m where m.sirket_id=s.id and m.gun=v_gun),0) into v_marj;$a$),
    jsonb_build_array('oyun', 'npc_isletme_tick', $a$ns.adet>0 order by ns.urun for update of ns$a$, $a$ns.adet>0 order by random() for update of ns$a$),
    jsonb_build_array('oyun', 'npc_isletme_tick', $a$format('NPC satış: %s adet %s (KDV ve kâr vergisi dahil)',v_adet,st.urun)$a$,
      $a$format('NPC satış: %s adet %s (KDV ve kâr vergisi dahil)',v_adet,(select replace(replace(uk.ad,' (adet)',''),' (litre)','') from oyun.npc_urun_katalog uk where uk.kod=st.urun))$a$),
    jsonb_build_array('public', 'npc_isletme_panel', $a$from(select urun,adet,tutar,maliyet,vergi,isletme_gideri,tur,zaman$a$,
      $a$from(select coalesce((select uk.ad from oyun.npc_urun_katalog uk where uk.kod=urun),urun) urun,adet,tutar,maliyet,vergi,isletme_gideri,tur,zaman$a$)))
  loop
    select pg_get_functiondef(p.oid) into strict f from pg_proc p where p.pronamespace = (y->>0)::regnamespace and p.proname = y->>1;
    if position(y->>3 in f) > 0 then continue;
    elsif position(y->>2 in f) > 0 then execute replace(f, y->>2, y->>3);
    else raise exception 'Yama yeri bulunamadı: %', y->>1; end if;
  end loop;
end $yama$;
