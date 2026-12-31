-- Valilik teklifi sınaması: canlıda ya da yapı kopyasında çalışır, HER ZAMAN hata vererek geri alınır (son satır raise exception). Önce sql/zz_20261231_vali_teklif.sql.
do $t$
declare cb uuid; g uuid; v uuid; e uuid; il1 smallint; il2 smallint; ilv smallint; r jsonb; tid bigint; n int; s text := ''; ok int := 0; m text; x record; gkad text; ekad text; vkad text; gparti bigint; gil smallint; evali uuid;
begin
  select user_id into cb from oyun.makamlar where tur = 'cb' and bit is null;
  select pa.gb, pa.id into g, gparti from oyun.partiler pa join oyun.profiller p on p.id = pa.gb where not pa.kapali and pa.gb_vekil is null and pa.gb <> cb and oyun.vali_devlet_gorevi(pa.gb) is null and oyun.vali_bekleyen_adaylik(pa.gb) is null and not p.yasakli
    and (select count(*) from oyun.profiller q where q.parti_id = pa.id) > 5 limit 1;
  select h.user_id into e from oyun.vali_havuz h join oyun.profiller p on p.id = h.user_id where h.durum = 'aday' and not p.yasakli and not oyun.vali_aktif(h.user_id) and oyun.vali_teklif_engel(h.user_id) is null and h.user_id not in (cb, g) limit 1;
  select a.hedef, a.il_id into v, ilv from oyun.icisleri_atama a where a.tur = 'vali' and a.durum = 'aktif' and a.bitis is null and oyun.vali_devlet_gorevi(a.hedef) is null and exists (select 1 from oyun.vali_havuz h where h.user_id = a.hedef and h.durum = 'aday') and not exists (select 1 from oyun.sokak_isgal) limit 1;
  if v is null then select a.hedef, a.il_id into v, ilv from oyun.icisleri_atama a join oyun.vali_havuz h on h.user_id = a.hedef and h.durum = 'aday' where a.tur = 'vali' and a.durum = 'aktif' and a.bitis is null limit 1; end if;
  select a.il_id, a.hedef into il1, evali from oyun.icisleri_atama a where a.tur = 'vali' and a.durum = 'aktif' and a.bitis is null and a.il_id <> ilv order by a.il_id desc limit 1;
  select i.id into il2 from oyun.iller i where i.id not in (il1, ilv) order by i.id desc limit 1;
  if cb is null or g is null or e is null or v is null then raise exception 'tohum yok: % % % %', cb, g, e, v; end if;
  gkad := oyun.kad(g); ekad := oyun.kad(e); vkad := oyun.kad(v); select il_id into gil from oyun.profiller where id = g;
  insert into oyun.vali_havuz(user_id, giris, durum) values (g, now(), 'aday') on conflict (user_id) do update set durum = 'aday', cikis = null;
  perform set_config('request.jwt.claim.sub', cb::text, true); perform set_config('request.jwt.claims', jsonb_build_object('sub', cb, 'role', 'authenticated')::text, true);
  -- 1 genel başkana teklif: hiçbir şey değişmez, mevcut vali kalır
  r := public.vali_ata(gkad, il1);
  if (select gb from oyun.partiler where id = gparti) = g and (select parti_id from oyun.profiller where id = g) = gparti and not oyun.vali_aktif(g) and exists (select 1 from oyun.icisleri_atama where il_id = il1 and hedef = evali and durum = 'aktif') then ok := ok + 1; else s := s || ' [1 teklif dokundu]'; end if;
  if jsonb_array_length(r -> 'teklifler') = 1 and r -> 'teklifim' = 'null'::jsonb then ok := ok + 1; else s := s || ' [2 teklifler ' || coalesce((r -> 'teklifler')::text, '-') || ']'; end if;
  select metin into m from oyun.bildirimler where user_id = g order by id desc limit 1; if m like '%teklif etti%genel başkanlığın%parti üyeliğin%' then ok := ok + 1; else s := s || ' [3 bildirim: ' || m || ']'; end if;
  begin perform public.vali_ata(gkad, il1); s := s || ' [4 aynı teklif]'; exception when others then if sqlerrm like '%zaten cevap bekliyor%' then ok := ok + 1; else s := s || ' [4 ' || sqlerrm || ']'; end if; end;
  begin perform public.vali_ata(gkad, il2); s := s || ' [5 ikinci il]'; exception when others then if sqlerrm like '%başka bir valilik teklifi%' then ok := ok + 1; else s := s || ' [5 ' || sqlerrm || ']'; end if; end;
  -- 6 aday görür, ret
  perform set_config('request.jwt.claim.sub', g::text, true); perform set_config('request.jwt.claims', jsonb_build_object('sub', g, 'role', 'authenticated')::text, true);
  r := public.vali_durum(); tid := (r #>> '{teklifim,id}')::bigint; if tid is not null and jsonb_array_length(r #> '{teklifim,kayip}') >= 2 then ok := ok + 1; else s := s || ' [6 teklifim ' || coalesce((r -> 'teklifim')::text, '-') || ']'; end if;
  if oyun.bekleyen_islerim_asil()::text like '%vali_teklif%' then ok := ok + 1; else s := s || ' [7 bekleyen iş]'; end if;
  r := public.vali_teklif_yanit(tid, false); if r -> 'teklifim' = 'null'::jsonb and (select gb from oyun.partiler where id = gparti) = g and not oyun.vali_aktif(g) then ok := ok + 1; else s := s || ' [8 ret]'; end if;
  begin perform public.vali_teklif_yanit(tid, true); s := s || ' [9 iki kez]'; exception when others then if sqlerrm like '%geçerli değil%' then ok := ok + 1; else s := s || ' [9 ' || sqlerrm || ']'; end if; end;
  begin perform public.vali_ata(ekad, il1); s := s || ' [10 yetkisiz]'; exception when others then if sqlerrm like '%Cumhurbaşkanı veya İçişleri%' then ok := ok + 1; else s := s || ' [10 ' || sqlerrm || ']'; end if; end;
  -- 11 CB: aynı ile ikinci kişi → ilk teklif geri çekilir
  perform set_config('request.jwt.claim.sub', cb::text, true); perform set_config('request.jwt.claims', jsonb_build_object('sub', cb, 'role', 'authenticated')::text, true);
  perform public.vali_ata(gkad, il1); perform public.vali_ata(ekad, il1);
  if (select durum from oyun.vali_teklif where aday = g order by id desc limit 1) = 'geri' and (select count(*) from oyun.vali_teklif where il_id = il1 and durum = 'bekliyor') = 1 then ok := ok + 1; else s := s || ' [11 yer değiştirme]'; end if;
  -- 12 başkasının teklifi kabul edilemez, 13 kabul → vali, eski vali düşer
  select id into tid from oyun.vali_teklif where aday = e and durum = 'bekliyor';
  begin perform public.vali_teklif_yanit(tid, true); s := s || ' [12 başkası]'; exception when others then if sqlerrm like '%sana ait değil%' then ok := ok + 1; else s := s || ' [12 ' || sqlerrm || ']'; end if; end;
  perform set_config('request.jwt.claim.sub', e::text, true); perform set_config('request.jwt.claims', jsonb_build_object('sub', e, 'role', 'authenticated')::text, true);
  r := public.vali_teklif_yanit(tid, true);
  if (r #>> '{gorevim,il_id}')::int = il1 and (select parti_id from oyun.profiller where id = e) is null and (select il_id from oyun.profiller where id = e) = il1 and not exists (select 1 from oyun.icisleri_atama where il_id = il1 and hedef = evali and durum = 'aktif')
    and (select durum from oyun.vali_teklif where id = tid) = 'kabul' then ok := ok + 1; else s := s || ' [13 kabul ' || coalesce((r -> 'gorevim')::text, '-') || ']'; end if;
  -- 14 görevdeki vali başka ile hemen atanır
  perform set_config('request.jwt.claim.sub', cb::text, true); perform set_config('request.jwt.claims', jsonb_build_object('sub', cb, 'role', 'authenticated')::text, true);
  perform public.vali_ata(vkad, il2); if exists (select 1 from oyun.icisleri_atama where il_id = il2 and hedef = v and durum = 'aktif') then ok := ok + 1; else s := s || ' [14 nakil]'; end if;
  -- 15 geri çekme, 16 havuzdan çıkınca düşer, 17 süre dolar
  perform public.vali_ata(gkad, ilv); select id into tid from oyun.vali_teklif where aday = g and durum = 'bekliyor'; perform public.vali_teklif_geri(tid); if (select durum from oyun.vali_teklif where id = tid) = 'geri' then ok := ok + 1; else s := s || ' [15 geri]'; end if;
  perform public.vali_ata(gkad, ilv); update oyun.vali_havuz set durum = 'ayrildi', oto_donus = true, cikis = now() where user_id = g; if (select durum from oyun.vali_teklif where aday = g order by id desc limit 1) = 'dustu' then ok := ok + 1; else s := s || ' [16 düşme]'; end if;
  perform oyun.vali_havuz_oto_donus_tick(); if (select durum from oyun.vali_havuz where user_id = g) = 'ayrildi' then ok := ok + 1; else s := s || ' [17 GB havuza döndü]'; end if;
  update oyun.vali_havuz set durum = 'aday' where user_id = g; perform public.vali_ata(gkad, ilv); update oyun.vali_teklif set son = now() - interval '1 minute' where aday = g and durum = 'bekliyor'; perform oyun.vali_havuz_oto_donus_tick();
  if (select durum from oyun.vali_teklif where aday = g order by id desc limit 1) = 'doldu' and (select gb from oyun.partiler where id = gparti) = g then ok := ok + 1; else s := s || ' [18 süre]'; end if;
  -- 19 genel başkan kabul ederse sonuçlar listelendiği gibi
  perform public.vali_ata(gkad, ilv); select id into tid from oyun.vali_teklif where aday = g and durum = 'bekliyor';
  perform set_config('request.jwt.claim.sub', g::text, true); perform set_config('request.jwt.claims', jsonb_build_object('sub', g, 'role', 'authenticated')::text, true);
  perform public.vali_teklif_yanit(tid, true); if oyun.vali_aktif(g) and (select gb from oyun.partiler where id = gparti) is distinct from g then ok := ok + 1; else s := s || ' [19 GB kabul]'; end if;
  raise exception 'SINAMA % / 19 TAMAM%', ok, case when s = '' then '' else ' · OLMADI:' || s end;
end $t$;
