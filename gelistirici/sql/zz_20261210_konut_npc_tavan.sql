-- 10.12.2026 — Konut/dükkân NPC alıcı fiyat sınırının oyuncuya gösterilmesi
-- Şikâyet: Balkes İnşaat (Çevre Yolu Konutları) daireleri 220.000 ₺'ye satılmıyor.
-- Sebep: oyun.eko_konut_npc_tick, birim maliyet × konut_marj × 1,25 üstündeki bölümlere NPC alıcı göndermez
-- (bu binada ~212.000 ₺). Oyuncu bu sınırı göremiyordu. Satış mantığı DEĞİŞMEDİ; yalnız bilgi verilir.
-- Tekrar çalıştırılabilir.

-- Tick ile birebir aynı formül: ref = birim_maliyet × konut_marj; NPC tavanı = ref × 1,25.
create or replace function oyun.konut_npc_tavan(p_bolum bigint)
returns jsonb language plpgsql stable security definer set search_path to '' as $$
declare n oyun.npc_kanal_ayar := oyun.nk_a(); r record; ref numeric;
begin
  if n.id is null or not (n.aktif or 'insaat' = any(n.kanal_acik)) then return null; end if;
  select b.tur, b.satis_fiyati,
         round((y.maliyet + coalesce(a.fiyat, 0)) / greatest(1, y.daire_sayisi + y.dukkan_sayisi), 2) as birim_maliyet
    into r
    from oyun.eko_bolumler b
    join oyun.eko_yapilar y on y.id = b.yapi_id
    left join oyun.eko_arsalar a on a.id = y.arsa_id
   where b.id = p_bolum;
  if not found then return null; end if;
  ref := round(greatest(r.birim_maliyet, 1) * greatest(1, n.konut_marj));
  return jsonb_build_object(
    'tavan', floor(ref * 1.25),
    'ideal', ref,
    'maliyet', r.birim_maliyet,
    'asiyor', r.satis_fiyati > ref * 1.25);
end $$;

-- Portföy: her bölüm için NPC sınırı (npc_tavan, npc_ideal, npc_asiyor) eklendi; diğer alanlar aynı.
CREATE OR REPLACE FUNCTION public.sirket_insaat_portfoyu(p_sirket bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$/*npc_konut*//*npc_tavan*/
declare v_u uuid := auth.uid();
begin
 if v_u is null then raise exception 'Oturum açmalısın.'; end if;
 if not exists (
  select 1 from oyun.sirket_ortaklari o
  join oyun.sirketler s on s.id=o.sirket_id
  where o.user_id=v_u and o.pay>0 and o.sirket_id=p_sirket and s.aktif
 ) then raise exception 'Bu şirketin bilgilerini görme yetkin yok.'; end if;
 if not exists (
  select 1 from oyun.eko_isletmeler ei where ei.sirket_id=p_sirket and ei.tur='insaat'
 ) then raise exception 'Bu şirket müteahhitlik şirketi değil.'; end if;
 return jsonb_build_object(
  'sirket_id',p_sirket,
  'arsalar',coalesce((
   select jsonb_agg(jsonb_build_object(
    'id',a.id,'il_id',a.il_id,'il',i.ad,'m2',a.alan_m2,
    'kapasite',a.kademe,'alis_bedeli',a.fiyat,'alis_zamani',a.alis_zamani
   ) order by a.alis_zamani desc nulls last,a.id desc)
   from oyun.eko_arsalar a
   join oyun.iller i on i.id=a.il_id
   where a.sahibi_sirket=p_sirket
   and not exists (select 1 from oyun.eko_yapilar y where y.arsa_id=a.id)
  ),'[]'::jsonb),
  'projeler',coalesce((
   select jsonb_agg(jsonb_build_object(
    'id',y.id,'ad',y.ad,'il_id',y.il_id,'il',i.ad,'arsa_id',y.arsa_id,
    'daire',y.daire_sayisi,'dukkan',y.dukkan_sayisi,
    'maliyet',y.maliyet,'baslangic',y.baslangic,'bitis',y.bitis,
    'tamamlandi',y.bitis<=oyun.simdi(),
    'satilan', (select count(*) from oyun.eko_bolumler bb where bb.yapi_id=y.id and (bb.sahibi is not null or bb.satildi is not null)),
    'bolumler',coalesce((
      select jsonb_agg(jsonb_build_object(
        'id',b.id,'tur',b.tur,'sira',b.sira,'m2',b.alan_m2,
        'fiyat',b.satis_fiyati,'satildi',(b.sahibi is not null or b.satildi is not null),
        'npc_tavan',(oyun.konut_npc_tavan(b.id)->>'tavan')::numeric,
        'npc_ideal',(oyun.konut_npc_tavan(b.id)->>'ideal')::numeric,
        'npc_asiyor',coalesce((oyun.konut_npc_tavan(b.id)->>'asiyor')::boolean,false)
      ) order by b.sira) from oyun.eko_bolumler b where b.yapi_id=y.id
    ),'[]'::jsonb)
   ) order by y.baslangic desc,y.id desc)
   from oyun.eko_yapilar y
   join oyun.iller i on i.id=y.il_id
   where y.sirket_id=p_sirket
  ),'[]'::jsonb)
 );
end;
$function$;

-- Fiyat güncellenince sınır aşılıyorsa güncelleyene uygulama içi bildirim
-- (telefonlardaki eski uygulamada da görünür; mağaza güncellemesi gerekmez).
create or replace function oyun.tg_bolum_fiyat_npc_uyari()
returns trigger language plpgsql security definer set search_path to '' as $$
declare v_u uuid := auth.uid(); j jsonb; v_ad text;
begin
  if v_u is null or new.sahibi is not null or new.satildi is not null
     or new.satis_fiyati is not distinct from old.satis_fiyati then return new; end if;
  j := oyun.konut_npc_tavan(new.id);
  if j is null or not coalesce((j->>'asiyor')::boolean, false) then return new; end if;
  select y.ad into v_ad from oyun.eko_yapilar y where y.id = new.yapi_id;
  perform oyun.bildir(v_u, format(
    '%s · %s #%s: %s ₺ fiyat, NPC alıcı sınırının üstünde. NPC alıcılar bu bölüm için en fazla %s ₺ öder; bu fiyattan yalnız oyuncular satın alabilir. Hızlı satış için %s ₺ civarı uygundur.',
    coalesce(v_ad, 'Proje'), case new.tur when 'daire' then 'Daire' else 'Dükkân' end, new.sira,
    oyun.tl(new.satis_fiyati), oyun.tl((j->>'tavan')::numeric), oyun.tl((j->>'ideal')::numeric)), oyun.simdi());
  return new;
exception when others then
  return new;  -- bildirim hiçbir zaman fiyat güncellemesini durdurmaz
end $$;

drop trigger if exists bolum_fiyat_npc_uyari on oyun.eko_bolumler;
create trigger bolum_fiyat_npc_uyari after update of satis_fiyati on oyun.eko_bolumler
  for each row execute function oyun.tg_bolum_fiyat_npc_uyari();
