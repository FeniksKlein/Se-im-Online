-- 11.12.2026 · Destek #1926 (wtfÇARMAN, Ercan: "Ekle"): mağaza satışlarında fiş dökümü.
-- eko_ticaret_panel.satislar satırlarına KDV ve kurumlar vergisi ayrı ayrı eklenir
-- (eko_vergi_hareket: kdv/npc_sale ve kurumlar/npc_branch, kaynak_id = eko_npc_satis.id).
-- Eski alanlar aynen kalır; mağazadaki eski uygulama etkilenmez.
do $$
declare d text := pg_get_functiondef('public.eko_ticaret_panel()'::regprocedure);
begin
  if strpos(d, '/*SATIS_FISI*/') > 0 then return; end if;
  if strpos(d, '''kar'',x.net_kar,''musteri'',x.musteri_kesimi,') = 0 then
    raise exception 'eko_ticaret_panel: beklenen satış satırı bulunamadı';
  end if;
  d := replace(d, '''kar'',x.net_kar,''musteri'',x.musteri_kesimi,',
    '''kar'',x.net_kar,''musteri'',x.musteri_kesimi, /*SATIS_FISI*/
 ''kdv'',(select v.tutar from oyun.eko_vergi_hareket v where v.kod=''kdv'' and v.kaynak=''npc_sale'' and v.kaynak_id=x.id and v.sirket_id=x.sirket_id and v.oyuncu is null),
 ''kdv_oran'',(select v.oran from oyun.eko_vergi_hareket v where v.kod=''kdv'' and v.kaynak=''npc_sale'' and v.kaynak_id=x.id and v.sirket_id=x.sirket_id and v.oyuncu is null),
 ''kurumlar'',(select v.tutar from oyun.eko_vergi_hareket v where v.kod=''kurumlar'' and v.kaynak=''npc_branch'' and v.kaynak_id=x.id and v.sirket_id=x.sirket_id and v.oyuncu is null),');
  execute d;
end $$;
