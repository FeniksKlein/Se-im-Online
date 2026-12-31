-- 31.12.2026 · Makam odaları sunucu sınaması. Yalnız okur; modül açma dahil her şey sondaki bilerek atılan hatayla geri alınır. Beklenen: "TAMAM …" iletisi.
do $t$
declare u uuid; b uuid; v jsonb; x jsonb; n int; il int; ad text;
begin
  select m.user_id into b from oyun.makamlar m join oyun.profiller p on p.id = m.user_id and not coalesce(p.yasakli, false) where m.tur = 'bakan' and m.bit is null limit 1;
  select p.id into u from oyun.profiller p where not coalesce(p.yasakli, false) and p.il_id is not null and not exists (select 1 from oyun.makam_sahipleri() s where s.user_id = p.id) and not exists (select 1 from oyun_yonetim.kayit_basvurulari k where k.user_id = p.id and (k.durum <> 'onaylandi' or k.ad_bekliyor)) order by p.son_gorulme desc nulls last limit 1;
  perform set_config('request.jwt.claims', jsonb_build_object('sub', u, 'role', 'authenticated')::text, true);
  update oyun.uzaktan_modul_ayar set acik = false where kod = 'makam_odalari';
  if (public.makam_odalari('bakan') ->> 'acik')::boolean or (public.makam_odam() ->> 'acik')::boolean then raise exception 'HATA kapalıyken veri döndü'; end if;
  update oyun.uzaktan_modul_ayar set acik = true where kod = 'makam_odalari';
  v := public.makam_odalari('bakan'); select count(*) into n from oyun.bakanliklar where aktif;
  if jsonb_array_length(v -> 'odalar') <> n or jsonb_array_length(v -> 'benim') <> 0 then raise exception 'HATA bakan sayısı %', jsonb_array_length(v -> 'odalar'); end if;
  for il in 1..81 loop v := public.makam_odalari('il', il); if (select count(*) from jsonb_array_elements(v -> 'odalar') q where q ->> 'oda' in ('vali', 'bel')) <> 2 then raise exception 'HATA il %', il; end if; end loop;
  v := public.makam_odalari('il'); if (v ->> 'il')::int <> (select il_id from oyun.profiller where id = u) then raise exception 'HATA kendi ili gelmedi'; end if;
  v := public.makam_odalari('devlet'); if (select count(*) from jsonb_array_elements(v -> 'odalar') q where q ->> 'oda' = 'tbmm') <> 1 then raise exception 'HATA tbmm'; end if;
  v := public.makam_odalari('kurum'); if jsonb_array_length(v -> 'odalar') < 1 then raise exception 'HATA kurum'; end if; ad := v -> 'odalar' -> -1 ->> 'kurum';
  if jsonb_array_length(public.makam_odalari('kurum', null, ad) -> 'odalar') < 1 or jsonb_array_length(public.makam_odalari('kurum', null, 'q§q') -> 'odalar') <> 0 then raise exception 'HATA arama'; end if;
  /* her sıfat randevu sisteminde geçerli olmalı */
  for x in select e from unnest(array['bakan', 'devlet', 'kurum']) g cross join lateral jsonb_array_elements(public.makam_odalari(g) -> 'odalar') e union all select e from jsonb_array_elements(public.makam_odalari('il', 34) -> 'odalar') e loop
    if x ->> 'sifat' is not null and x -> 'kisi' ->> 'kad' is not null and not exists (select 1 from oyun.gr_sifat((oyun.profil_bul(x -> 'kisi' ->> 'kad')).id, x ->> 'sifat')) then raise exception 'HATA sifat % %', x ->> 'sifat', x ->> 'unvan'; end if; end loop;
  begin perform public.makam_odalari('x'); raise exception 'HATA geçersiz grup geçti'; exception when others then if sqlerrm not like 'Makam grubu%' then raise; end if; end;
  begin perform public.makam_odalari('il', 99); raise exception 'HATA geçersiz il geçti'; exception when others then if sqlerrm not like 'İl geçersiz%' then raise; end if; end;
  v := public.makam_odam((select kad from oyun.profiller where id = b)); if not exists (select 1 from jsonb_array_elements(v -> 'odalar') q where q ->> 'makam' = 'bakan') then raise exception 'HATA bakan kartı'; end if;
  perform set_config('request.jwt.claims', jsonb_build_object('sub', b, 'role', 'authenticated')::text, true);
  v := public.makam_odam(); if not (v -> 'odalar' -> 0 ->> 'ben')::boolean then raise exception 'HATA kendi odası'; end if;
  if has_function_privilege('anon', 'public.makam_odalari(text,integer,text)', 'execute') or has_function_privilege('authenticated', 'oyun.mko_json(text,smallint,text,uuid,uuid)', 'execute') then raise exception 'HATA izin'; end if;
  raise exception 'TAMAM (geri alındı)';
end $t$;
