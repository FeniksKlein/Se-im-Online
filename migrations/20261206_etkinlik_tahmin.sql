-- 2026-12-06: Etkinlik kurma ekranı için tahmini sanal katılım ve net sonuç (uc_etkinlik_tick ile aynı model).
-- Oyuncu fiyat/kapasite/il/tarih değiştirdikçe tahmin güncellenir; en kârlı bilet fiyatı önerilir.
-- Canlıya 2026-12-06 23:20'de uygulandı. Salt okunur (STABLE), oyuncu verisi değiştirmez.
CREATE OR REPLACE FUNCTION public.uc_etkinlik_tahmin(p_sirket bigint, p_tur text, p_il integer, p_kapasite integer, p_bilet numeric, p_zaman timestamp with time zone DEFAULT NULL::timestamp with time zone)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
-- ETK_TAHMIN 2026-12-06: etkinlik kurmadan önce tahmini sanal katılım ve net sonuç (uc_etkinlik_tick ile aynı model).
declare
 u uuid := auth.uid(); t timestamptz := oyun.simdi(); n oyun.npc_kanal_ayar := oyun.nk_a();
 z timestamptz := coalesce(p_zaman, oyun.simdi() + interval '48 hours');
 kap int := least(500, greatest(30, coalesce(p_kapasite, 100)));
 tur text := case when p_tur in ('konser','fuar','forum','konferans') then p_tur else 'konferans' end;
 mekan numeric := 5000 + least(500, greatest(30, coalesce(p_kapasite, 100))) * 80;
 yeni boolean; so numeric; kdvf numeric; endeks numeric; ref numeric; te numeric; marka numeric := 20;
 n7 int := 0; m2 int := 0; kalan numeric; yon boolean := false;
 b numeric; i int; r numeric; d numeric; g int; birim numeric; gl int; gh int; nl numeric; nh numeric;
 en_b numeric; en_net numeric := null; netm numeric; gm int;
begin
 if u is null then raise exception 'Giriş gerekli'; end if;
 if p_sirket is not null and oyun.sirket_yonetici_mi(p_sirket, u) then yon := true; end if;
 yeni := n.id is not null and (n.aktif or 'etkinlik' = any(n.kanal_acik));
 so := case tur when 'konser' then .09 when 'fuar' then .07 when 'forum' then .05 else .06 end;
 kdvf := coalesce(oyun.eko_vergi_oran('kdv'), 0); kdvf := kdvf / (100 + kdvf);
 endeks := coalesce((select x.endeks from oyun.ulke x where x.id = 1), 1);
 ref := coalesce((n.etk_ref ->> tur)::numeric, 500) * endeks;
 te := coalesce(case when oyun.il_ekonomi_acik() and p_il is not null then oyun.il_talep_endeksi(p_il::smallint) end, 1);
 if yon then
   marka := coalesce((select ps.marka from oyun.pazar_sirket ps where ps.sirket_id = p_sirket), 20);
   select count(*) into n7 from oyun.uc_etkinlik e where e.sirket_id = p_sirket
     and ((e.durum = 'bitti' and e.zaman > z - interval '7 days') or (e.durum = 'planlandi' and e.zaman < z));
   if yeni then kalan := oyun.nk_kalan(p_sirket, 'etkinlik', t); end if;
 end if;
 if p_il is not null then
   select count(*) into m2 from oyun.uc_etkinlik e where e.il_id = p_il::smallint and e.durum in ('bitti','planlandi')
     and e.zaman between z - interval '24 hours' and z + interval '24 hours';
 end if;
 -- Fiyat taraması: 50..3000 (60 adım) + oyuncunun fiyatı; her fiyat için düşük/orta/yüksek talep
 for i in 0..60 loop
   b := case when i = 60 then least(3000, greatest(50, coalesce(p_bilet, 400))) else 50 + i * 50 end;
   if i < 60 and b > 3000 then continue; end if;
   birim := b * (1 - so - .03 - kdvf);
   foreach r in array array[.82, 1.0, 1.20] loop
     if yeni then
       d := n.etk_doluluk * least(1.15, power(ref / greatest(b, 1), n.etk_esneklik))
            * least(1.0, 0.30 + 0.20 * te) * (0.55 + 0.45 * least(100, greatest(0, marka)) / 100)
            / (1 + 0.30 * n7) / (1 + 0.20 * m2) * r;
       d := least(.90, greatest(.02, d));
     else
       d := least(.78, greatest(.06, .48 * sqrt(900.0 / greatest(100, b))
            * case tur when 'konser' then 1.10 when 'fuar' then .95 when 'forum' then .90 else 1.00 end * r));
     end if;
     g := least(kap, greatest(0, round(kap * d)::integer));
     if yeni and kalan is not null and birim > 0 then g := least(g, greatest(0, floor((kalan + mekan) / birim)::integer)); end if;
     if yeni and birim > 0 then g := greatest(g, least(kap, ceil((mekan + 1) / birim)::integer)); end if;
     -- net sonuç (sponsor ve oyuncu biletleri hariç)
     netm := g * b - mekan - round(g * b * so) - round(g * b * .03) - oyun.eko_vergi_hesap('satis', g * b);
     netm := netm - oyun.eko_vergi_hesap('kar', greatest(0, netm));
     if r = .82 then gl := g; nl := netm; elsif r = 1.20 then gh := g; nh := netm; else gm := g;
       if i < 60 and (en_net is null or netm > en_net) then en_net := netm; en_b := b; end if;
     end if;
   end loop;
 end loop;
 if en_net is null or en_net < mekan * 0.10 then en_b := null; end if;
 return jsonb_build_object(
   'dusuk', gl, 'yuksek', gh, 'net_dusuk', round(nl), 'net_yuksek', round(nh), 'salon', mekan,
   'onerilen_bilet', en_b, 'onerilen_net', round(en_net),
   'rakip_etkinlik', m2, 'haftalik_etkinlik', n7, 'il_talep', round(te, 2),
   'not', 'Tahmin; sponsor ve oyuncu biletleri hariç. Aynı ilde aynı gün etkinlik sayısı ve şirketin haftalık etkinlik sayısı katılımı düşürür.');
end $function$;
grant execute on function public.uc_etkinlik_tahmin(bigint, text, integer, integer, numeric, timestamptz) to authenticated;
