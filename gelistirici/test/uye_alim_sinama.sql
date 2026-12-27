-- Onaylı üye alımı sınaması. zz_20261227_uye_alim_onay.sql'in hemen ardından, AYNI işlemde çalışır; yaptığı her şeyi geri alır.
-- Beklenmeyen sonuçta hata verir (kurulum da geri alınır).
do $sinama$
declare pa oyun.partiler; gby uuid; u1 uuid; u2 uuid; u3 uuid; r jsonb; bid bigint; t timestamptz := oyun.simdi(); acik bigint; yk uuid[] := '{}'; aday uuid;
begin
  select q.* into pa from oyun.partiler q where not q.kapali and q.gb is not null and not exists (select 1 from oyun.parti_uye_ayar a where a.parti_id = q.id)
     and exists (select 1 from oyun.profiller x where x.id = q.gb and not coalesce(x.yasakli, false))
     and exists (select 1 from oyun.parti_gby g join oyun.profiller x on x.id = g.user_id and x.parti_id = q.id and not coalesce(x.yasakli, false) where g.parti_id = q.id and not oyun.gby_yetkili(g.user_id, q.id, 'uye')) order by q.id limit 1;
  select g.user_id into gby from oyun.parti_gby g join oyun.profiller x on x.id = g.user_id and x.parti_id = pa.id and not coalesce(x.yasakli, false) where g.parti_id = pa.id limit 1;
  select id into acik from oyun.partiler where not kapali and gb is not null and id <> pa.id order by id limit 1;
  -- Partiye girebilen (vali, yargıç, büyükelçi vb. olmayan) üç bağımsız oyuncu: üyelik denenir, geri alınır.
  for aday in select x.id from oyun.profiller x where x.parti_id is null and not coalesce(x.yasakli, false)
     and not exists (select 1 from oyun.makamlar m where m.user_id = x.id and m.bit is null)
     and not exists (select 1 from oyun.pdk_yasak y where y.user_id = x.id) order by x.son_gorulme desc nulls last limit 40 loop
    exit when cardinality(yk) >= 3;
    begin
      perform set_config('request.jwt.claims', json_build_object('sub', aday, 'role', 'authenticated')::text, true), set_config('request.jwt.claim.sub', aday::text, true);
      perform oyun.profilim();
      update oyun.profiller set parti_id = pa.id, parti_at = t where id = aday;
      raise exception 'UYGUN';
    exception when others then if sqlerrm = 'UYGUN' then yk := yk || aday; end if;
    end;
  end loop;
  u1 := yk[1]; u2 := yk[2]; u3 := yk[3];
  if pa.id is null or gby is null or u3 is null or acik is null then raise exception 'SINAMA: örnek oyuncu bulunamadı'; end if;
  begin
    -- 1) Onay kapalıyken eski düzen: doğrudan üyelik
    perform set_config('request.jwt.claims', json_build_object('sub', u3, 'role', 'authenticated')::text, true), set_config('request.jwt.claim.sub', u3::text, true);
    perform public.partiye_katil(pa.id);
    if (select parti_id from oyun.profiller where id = u3) is distinct from pa.id then raise exception 'SINAMA 1'; end if;
    perform public.partiden_ayril();
    -- 2) Yardımcı ayarı değiştiremez, genel başkan değiştirir
    perform set_config('request.jwt.claims', json_build_object('sub', gby, 'role', 'authenticated')::text, true), set_config('request.jwt.claim.sub', gby::text, true);
    begin perform public.parti_uye_alim_ayar(true, 'gb'); raise exception 'SINAMA 2'; exception when others then if sqlerrm = 'SINAMA 2' then raise; end if; end;
    perform set_config('request.jwt.claims', json_build_object('sub', pa.gb, 'role', 'authenticated')::text, true), set_config('request.jwt.claim.sub', pa.gb::text, true);
    r := public.parti_uye_alim_ayar(true, 'gb');
    if not (r->>'onay')::boolean or not (r->>'karar_verebilir')::boolean then raise exception 'SINAMA 2b %', r; end if;
    -- 3) Eski uygulama yolu (partiye_katil) başvuruya düşer; üyelik değişmez
    perform set_config('request.jwt.claims', json_build_object('sub', u1, 'role', 'authenticated')::text, true), set_config('request.jwt.claim.sub', u1::text, true);
    r := public.partiye_katil(pa.id);
    if r->'uye_basvuru' is null or (select parti_id from oyun.profiller where id = u1) is not null then raise exception 'SINAMA 3 %', r->'uye_basvuru'; end if;
    -- 4) Geri çekme, yeniden başvuru, liste başvurana kapalı
    perform public.parti_uye_basvuru_geri_al();
    r := public.parti_uye_basvur(pa.id, 'Merhaba, partiye katkı vermek istiyorum.');
    r := public.parti_uye_alim(pa.id);
    if r->'basvurum'->>'parti_id' is distinct from pa.id::text or r ? 'liste' then raise exception 'SINAMA 4 %', r; end if;
    bid := (r->'basvurum'->>'id')::bigint;
    begin perform public.parti_uye_karar(bid, true); raise exception 'SINAMA 4b'; exception when others then if sqlerrm = 'SINAMA 4b' then raise; end if; end;
    -- 5) Yetkisiz yardımcı karar veremez; yetki verilince özgeçmişi görür ve kabul eder
    perform set_config('request.jwt.claims', json_build_object('sub', gby, 'role', 'authenticated')::text, true), set_config('request.jwt.claim.sub', gby::text, true);
    begin perform public.parti_uye_karar(bid, true); raise exception 'SINAMA 5'; exception when others then if sqlerrm = 'SINAMA 5' then raise; end if; end;
    perform oyun.gby_yetki_yaz(pa.id, gby, 'uye', true, null, 'ozel', pa.gb, 'sınama');
    r := public.gbm_cv(oyun.kad(u1));
    if r->>'kad' is null or not exists (select 1 from jsonb_array_elements(public.gbm_panel()->'isler') x where x->>'kod' = 'uye_basvuru') then raise exception 'SINAMA 5b'; end if;
    r := public.parti_uye_karar(bid, true);
    if (select parti_id from oyun.profiller where id = u1) is distinct from pa.id or (select durum from oyun.parti_uye_basvuru where id = bid) <> 'kabul' then raise exception 'SINAMA 5c'; end if;
    -- 6) Beklerken başka partiye geçince düşer
    perform set_config('request.jwt.claims', json_build_object('sub', u2, 'role', 'authenticated')::text, true), set_config('request.jwt.claim.sub', u2::text, true);
    perform public.parti_uye_basvur(pa.id, null);
    perform public.partiye_katil(acik);
    if exists (select 1 from oyun.parti_uye_basvuru where user_id = u2 and durum = 'bekliyor') or (select parti_id from oyun.profiller where id = u2) is distinct from acik then raise exception 'SINAMA 6'; end if;
    -- 7) Ret: 24 saat yeniden başvuramaz
    perform public.parti_uye_basvur(pa.id, null);
    select id into bid from oyun.parti_uye_basvuru where user_id = u2 and durum = 'bekliyor';
    perform set_config('request.jwt.claims', json_build_object('sub', pa.gb, 'role', 'authenticated')::text, true), set_config('request.jwt.claim.sub', pa.gb::text, true);
    perform public.parti_uye_karar(bid, false);
    perform set_config('request.jwt.claims', json_build_object('sub', u2, 'role', 'authenticated')::text, true), set_config('request.jwt.claim.sub', u2::text, true);
    begin perform public.parti_uye_basvur(pa.id, null); raise exception 'SINAMA 7'; exception when others then if sqlerrm = 'SINAMA 7' then raise; end if; end;
    if (select parti_id from oyun.profiller where id = u2) is distinct from acik then raise exception 'SINAMA 7b'; end if;
    -- 8) Süre dolunca kendiliğinden kabul
    perform set_config('request.jwt.claims', json_build_object('sub', u3, 'role', 'authenticated')::text, true), set_config('request.jwt.claim.sub', u3::text, true);
    perform public.parti_uye_basvur(pa.id, null);
    update oyun.parti_uye_basvuru set son = t - interval '1 minute' where user_id = u3 and durum = 'bekliyor';
    perform oyun.uye_basvuru_tick();
    if (select parti_id from oyun.profiller where id = u3) is distinct from pa.id then
      raise exception 'SINAMA 8 %', (select neden from oyun.parti_uye_basvuru where user_id = u3 order by id desc limit 1); end if;
    -- 9) "Bütün MYK" seçilince yetkisi olmayan yardımcı da karar verebilir
    perform oyun.gby_yetki_yaz(pa.id, gby, 'uye', false, null, null, pa.gb, 'sınama');
    if oyun.uye_alim_yetkili(gby, pa.id) then raise exception 'SINAMA 9'; end if;
    update oyun.parti_uye_ayar set karar = 'myk' where parti_id = pa.id;
    if not oyun.uye_alim_yetkili(gby, pa.id) then raise exception 'SINAMA 9b'; end if;
    raise exception 'SINAMA_TAMAM';
  exception when others then
    if sqlerrm <> 'SINAMA_TAMAM' then raise; end if;
  end;
  perform set_config('request.jwt.claims', '', true), set_config('request.jwt.claim.sub', '', true);
  if exists (select 1 from oyun.parti_uye_basvuru) or exists (select 1 from oyun.parti_uye_ayar where parti_id = pa.id) then raise exception 'SINAMA geri alınamadı'; end if;
end $sinama$;
