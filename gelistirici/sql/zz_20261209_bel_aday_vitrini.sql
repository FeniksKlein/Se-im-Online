-- =====================================================================
--  09.12.2026 · BELEDİYE BAŞKANI ADAY VİTRİNİ (2026.12.09-14)
--  İstek (Ercan): "Partilerin nerede adayları kimler, bunları görebilecekleri ekran hazırla, yayına al."
--  public.bel_aday_vitrini(p_secim): sıradaki (yoksa son) belediye seçiminin 81 il aday listesi,
--  partilere göre sayılar. Oylar yalnız seçim sonuçlandıktan sonra döner. Salt okunur.
--  Ekran: aday_vitrini.js → belAdayVitriniAc()
-- =====================================================================
create or replace function public.bel_aday_vitrini(p_secim bigint default null) returns jsonb
language plpgsql stable security definer set search_path = '' as $f$
declare
  p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); s oyun.secimler; asama text; ek timestamptz; sonuc boolean;
begin
  if p.id is null then raise exception 'Önce giriş yapmalısın.'; end if;
  if p_secim is not null then select * into s from oyun.secimler where id = p_secim and tur = 'bel'; end if;
  if s.id is null then select * into s from oyun.secimler where tur = 'bel' and not coalesce(ara, false) and durum = 'bekliyor' order by oy_bas limit 1; end if;
  if s.id is null then select * into s from oyun.secimler where tur = 'bel' and not coalesce(ara, false) order by oy_bas desc limit 1; end if;
  if s.id is null then return jsonb_build_object('secim', null, 'iller', '[]'::jsonb, 'partiler', '[]'::jsonb); end if;
  sonuc := s.durum = 'tamam';
  asama := case when sonuc then 'sonuc' when t < s.oy_bas then 'aday' when t < s.oy_bit then 'oylama' else 'sayim' end;
  if not sonuc then ek := oyun.bel_ek_son(t); end if;
  return jsonb_build_object(
    'secim', jsonb_build_object('id', s.id, 'donem', s.donem, 'oy_bas', s.oy_bas, 'oy_bit', s.oy_bit, 'sonuc_at', s.sonuc_at, 'asama', asama, 'ek_son', ek),
    'benim_il', p.il_id,
    'benim_parti', p.parti_id,
    'partiler', coalesce((
      select jsonb_agg(jsonb_build_object('id', pa.id, 'kisa', pa.kisa, 'ad', pa.ad, 'renk', pa.renk, 'amblem', pa.amblem, 'aday', x.n) order by x.n desc, pa.id)
      from (select a.parti_id, count(*) n from oyun.adaylar a where a.secim_id = s.id and a.parti_id is not null group by a.parti_id) x
      join oyun.partiler pa on pa.id = x.parti_id), '[]'::jsonb),
    'iller', coalesce((
      select jsonb_agg(jsonb_build_object('id', i.id, 'ad', i.ad, 'adaylar', coalesce((
          select jsonb_agg(jsonb_build_object(
              'kad', pr.kad, 'ad', coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad), 'parti_id', a.parti_id,
              'yasadigi_il', case when pr.il_id is distinct from a.il_id then (select ad from oyun.iller where id = pr.il_id) end,
              'vaat', nullif(btrim(coalesce(a.vaat, '')), ''),
              'oy', case when sonuc then coalesce(a.oy, 0) end)
            order by case when sonuc then a.oy end desc nulls last, (a.parti_id is null), a.parti_id, a.id)
          from oyun.adaylar a join oyun.profiller pr on pr.id = a.user_id
          where a.secim_id = s.id and a.il_id = i.id), '[]'::jsonb)) order by i.ad)
      from oyun.iller i), '[]'::jsonb));
end $f$;

revoke all on function public.bel_aday_vitrini(bigint) from public, anon;
grant execute on function public.bel_aday_vitrini(bigint) to authenticated;
