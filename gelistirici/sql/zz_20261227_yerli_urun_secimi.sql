-- 27.12.2026 · Elektronik Mağazası: yerli üreticiden alınan malın hangi rafa gireceğini mağaza seçer (oyuncu isteği)
-- Çeviri perakende değere göredir (değer korunur). Fiyat tavanı seçilen ürünün sistem toptan fiyatının %110'u.
-- Eski elektronik_yerli_tedarik aynen durur (eski uygulamalar) ve 'elektronik' rafına alır.
create or replace function oyun.tek_esdeger_hedef(p_urun text, p_hedef text) returns numeric
 language sql stable set search_path to '' as $f$
  select round(k.onerilen_satis / nullif((select satis_ref from oyun.npc_urun_katalog where kod = p_hedef and sektor = 'elektronik_magaza'), 0), 4)
    from oyun.eko_urun_katalog k where k.kod = p_urun and k.grup = 'teknoloji' and k.aktif
$f$;

do $yama$
declare f text; y jsonb;
begin
  -- 1) Hedefli tedarik: canlıdaki işlevden türetilir.
  select pg_get_functiondef('public.elektronik_yerli_tedarik(bigint,bigint,text,integer)'::regprocedure) into strict f;
  if position('elektronik_yerli_tedarik_hedef' in f) = 0 then
    for y in select * from jsonb_array_elements(jsonb_build_array(
      jsonb_build_array($a$FUNCTION public.elektronik_yerli_tedarik(p_magaza bigint, p_fabrika bigint, p_urun text, p_adet integer)$a$,
                        $a$FUNCTION public.elektronik_yerli_tedarik_hedef(p_magaza bigint, p_fabrika bigint, p_urun text, p_adet integer, p_hedef text)$a$),
      jsonb_build_array($a$v_sahip uuid;
begin$a$, $a$v_sahip uuid; hd oyun.npc_urun_katalog;
begin$a$),
      jsonb_build_array($a$  if p_adet is null or p_adet < 1$a$, $a$  select * into hd from oyun.npc_urun_katalog where kod = p_hedef and sektor = 'elektronik_magaza';
  if hd.kod is null then raise exception 'Mağazanda hangi ürün olacağını seç.'; end if;
  hd.ad := replace(hd.ad, ' (adet)', '');
  if p_adet is null or p_adet < 1$a$),
      jsonb_build_array($a$v_es := oyun.tek_esdeger(p_urun);$a$, $a$v_es := oyun.tek_esdeger_hedef(p_urun, hd.kod);$a$),
      jsonb_build_array($a$almalısın (1 Elektronik ürün stoğu karşılığı).', ceil(1 / v_es)::int;$a$, $a$almalısın (1 % karşılığı).', ceil(1 / v_es)::int, hd.ad;$a$),
      jsonb_build_array($a$v_sistem := oyun.npc_piyasa_fiyati('elektronik', ps.il_id, 'alis');$a$, $a$v_sistem := oyun.npc_piyasa_fiyati(hd.kod, ps.il_id, 'alis');$a$),
      jsonb_build_array($a$alım yapılamaz: Elektronik ürün başına % ₺$a$, $a$alım yapılamaz: % başına % ₺$a$),
      jsonb_build_array($a$      oyun.tl(round(v_tutar / v_birim)), oyun.tl(round(v_sistem));$a$, $a$      hd.ad, oyun.tl(round(v_tutar / v_birim)), oyun.tl(round(v_sistem));$a$),
      jsonb_build_array($a$values (s.id, 'elektronik', v_birim, round(v_tutar / v_birim, 2), oyun.npc_piyasa_fiyati('elektronik', ps.il_id, 'satis'))$a$,
                        $a$values (s.id, hd.kod, v_birim, round(v_tutar / v_birim, 2), oyun.npc_piyasa_fiyati(hd.kod, ps.il_id, 'satis'))$a$),
      jsonb_build_array($a$values (s.id, 'elektronik', v_birim, v_tutar, v_tutar, 'alim')$a$, $a$values (s.id, hd.kod, v_birim, v_tutar, v_tutar, 'alim')$a$),
      jsonb_build_array($a$'elektronik_stok', v_birim,$a$, $a$'elektronik_stok', v_birim, 'hedef', hd.kod, 'hedef_ad', hd.ad,$a$)))
    loop
      if position(y->>0 in f) = 0 then raise exception 'Yama yeri bulunamadı: %', y->>0; end if;
      f := replace(f, y->>0, y->>1);
    end loop;
    execute f;
  end if;

  -- 2) Satıcı listesine seçilebilecek ürünler ve her biri için çeviri oranı eklenir (alanlar yalnız eklenir).
  select pg_get_functiondef('public.elektronik_yerli_saticilar(bigint)'::regprocedure) into strict f;
  if position('esdegerler' in f) = 0 then
    for y in select * from jsonb_array_elements(jsonb_build_array(
      jsonb_build_array($a$    'yonetici', oyun.sirket_yonetici_mi(p_magaza, u),$a$, $a$    'yonetici', oyun.sirket_yonetici_mi(p_magaza, u),
    'hedefler', (select jsonb_agg(jsonb_build_object('kod', q.kod, 'ad', replace(q.ad, ' (adet)', ''), 'alis', q.al, 'tavan', round(q.al * 1.10, 2)) order by q.kod <> 'elektronik', q.ad)
                   from (select c.kod, c.ad, oyun.npc_piyasa_fiyati(c.kod, ps.il_id, 'alis') al from oyun.npc_urun_katalog c where c.sektor = 'elektronik_magaza') q),$a$),
      jsonb_build_array($a$oyun.tek_esdeger(x.urun) esdeger,$a$, $a$oyun.tek_esdeger(x.urun) esdeger,
              (select jsonb_object_agg(c.kod, oyun.tek_esdeger_hedef(x.urun, c.kod)) from oyun.npc_urun_katalog c where c.sektor = 'elektronik_magaza') esdegerler,$a$)))
    loop
      if position(y->>0 in f) = 0 then raise exception 'Yama yeri bulunamadı: %', y->>0; end if;
      f := replace(f, y->>0, y->>1);
    end loop;
    execute f;
  end if;
end $yama$;
revoke all on function public.elektronik_yerli_tedarik_hedef(bigint, bigint, text, integer, text) from public, anon;
grant execute on function public.elektronik_yerli_tedarik_hedef(bigint, bigint, text, integer, text) to authenticated, service_role;
