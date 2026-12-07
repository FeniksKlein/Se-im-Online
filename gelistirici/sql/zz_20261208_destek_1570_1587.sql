-- =====================================================================
--  08.12.2026  DESTEK #1570 ve #1587 (yalnız sunucu; uygulama güncellemesi gerekmez)
--  #1587: Yüksek Mahkeme Meclis üyesi seçimi bitince tur tur oylar ekrandan kalkıyordu (son tur hiç görünmüyordu).
--         Sonuç metnine ve gazete haberine bütün turların oy dökümü eklenir. Seçim kuralı değişmedi.
--  #1570: Belediye ortak adayı: bel_destek_durum ekranın okuduğu 'ortak' ve 'kad' alanlarını göndermiyordu;
--         ön seçim sonuçlanmadan 'acik' dönüyordu (yanıltıcı uyarı). Destek kuralı değişmedi.
-- =====================================================================
create or replace function oyun.mahkeme_meclis_oy_dokumu(p_secim bigint)
 returns text language sql stable security definer set search_path to ''
as $function$
  select coalesce(' Oy dökümü: ' || string_agg(x.satir, ' · ' order by x.tur) || '.'
      || case when bool_or(x.son_esit) then ' Son turda oylar eşit olduğu için kural gereği önceki turun oylarına bakıldı.' else '' end, '')
  from (
    select (t->>'tur')::int as tur,
      (t->>'tur') || '. tur: ' || (select string_agg((r->>'kad') || ' ' || (r->>'oy'), ', ' order by o) from jsonb_array_elements(t->'sonuc') with ordinality z(r, o))
        || case when (t->>'katilim')::int > (select sum((r->>'oy')::int) from jsonb_array_elements(t->'sonuc') r)
             then format(' (%s oy, oylama bitmeden vekillik sona erdiği için sayılmadı)',
                    (t->>'katilim')::int - (select sum((r->>'oy')::int) from jsonb_array_elements(t->'sonuc') r)) else '' end as satir,
      (t->>'tur')::int >= 4 and (t->'sonuc'->0->>'oy') = (t->'sonuc'->1->>'oy') as son_esit
    from oyun.mahkeme_meclis_secim s, jsonb_array_elements(s.turlar) t
    where s.id = p_secim and jsonb_typeof(t->'sonuc') = 'array') x
$function$;
revoke all on function oyun.mahkeme_meclis_oy_dokumu(bigint) from public, anon, authenticated;

do $yama$
declare d text; y text;
begin
  d := pg_get_functiondef('oyun.mahkeme_meclis_secim_tick()'::regprocedure);
  if position('mahkeme_meclis_oy_dokumu' in d) = 0 then
    y := replace(d, $a$3. üyesi seçildi.', oyun.kad(ust.aday), s.tur_no, ust.oy)$a$,
                    $a$3. üyesi seçildi.', oyun.kad(ust.aday), s.tur_no, ust.oy) || oyun.mahkeme_meclis_oy_dokumu(s.id)$a$);
    if y = d then raise exception 'yama 1 tutmadı'; end if;
    d := y;
    y := replace(d, $a$turda %s oy.', s.tur_no, ust.oy)$a$, $a$turda %s oy.', s.tur_no, ust.oy) || oyun.mahkeme_meclis_oy_dokumu(s.id)$a$);
    if y = d then raise exception 'yama 2 tutmadı'; end if;
    execute y;
  end if;

  d := pg_get_functiondef('public.bel_destek_durum(bigint)'::regprocedure);
  if position('/*DESTEK_1570*/' in d) = 0 then
    y := replace(d, $a$'acik',s.id is not null and t<s.oy_bas,$a$,
      $a$'acik',/*DESTEK_1570*/ s.id is not null and t<s.oy_bas and exists(select 1 from oyun.secimler os
      where os.tur='bel_on' and os.donem=s.donem and os.durum<>'bekliyor' and t>=os.sonuc_at),$a$);
    if y = d then raise exception 'yama 3 tutmadı'; end if;
    d := y;
    y := replace(d, $a$'ittifak_ortagi',exists($a$, $a$'ortak',exists(select 1 from oyun.ittifak_uyeler x
         join oyun.ittifak_uyeler y on y.ittifak_id=x.ittifak_id
         where x.parti_id=p_parti and y.parti_id=a.parti_id),
      'ittifak_ortagi',exists($a$);
    if y = d then raise exception 'yama 4 tutmadı'; end if;
    d := y;
    y := replace(d, $a$'aday',oyun.kad(a.user_id),'parti',pa.kisa,'parti_id',x.hedef_parti_id$a$,
      $a$'aday',oyun.kad(a.user_id),'kad',oyun.kad(a.user_id),'parti',pa.kisa,'parti_id',x.hedef_parti_id$a$);
    if y = d then raise exception 'yama 5 tutmadı'; end if;
    execute y;
  end if;
end $yama$;

-- 7 Aralık seçiminin sonucu ve haberi de dökümü göstersin (yalnız metin)
update oyun.gazete g set metin = g.metin || oyun.mahkeme_meclis_oy_dokumu(s.id)
  from oyun.mahkeme_meclis_secim s
 where s.durum = 'bitti' and s.secilen is not null and s.sonuc not like '%Oy dökümü:%'
   and g.tur = 'atama' and g.zaman = s.tur_bit and g.baslik like 'Yüksek Mahkeme üyeliğine %' and g.metin not like '%Oy dökümü:%';
update oyun.mahkeme_meclis_secim s set sonuc = s.sonuc || oyun.mahkeme_meclis_oy_dokumu(s.id)
 where s.durum = 'bitti' and s.secilen is not null and s.sonuc not like '%Oy dökümü:%';
