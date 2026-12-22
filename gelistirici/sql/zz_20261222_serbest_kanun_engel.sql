-- 22.12.2026 (Ercan: "Olur"): 8303 sayılı serbest kanun vekil sayısını 300 yaptı sanıldı. Serbest metinle vekil sayısı, seçim barajı,
-- CB görev süresi, hükümet sistemi ve anayasa maddesi değiştirme teklifi verilemez; hata metni doğru teklif türünü söyler.
-- Canlıda: serbest_kanun_engel_20261222.
create or replace function oyun.serbest_kanun_engel(p_baslik text, p_metin text) returns text
language plpgsql stable set search_path to '' as $f$
declare b text := oyun.tr_kucuk(coalesce(p_baslik, '')); h text := oyun.tr_kucuk(regexp_replace(coalesce(p_baslik, '') || ' . ' || coalesce(p_metin, ''), '\s+', ' ', 'g'));
  son text := ' Serbest kanun tavsiye niteliğindedir, oyun kurallarını değiştirmez.';
begin
  if h ~ '(milletvekili|vekil|sandalye) say\S*.{0,90}(düşür|indir|azalt|artır|arttır|çıkar|değiş|olsun|olması|belirle)' or h ~ '[0-9]{3}\S* (milletvekili|vekil|sandalye)\S*.{0,40}(düşür|indir|çıkar|oluş)' then
    return 'Milletvekili sayısı kanunla değişmez, anayasa değişikliği gerekir. "Teklifin türü" kutusundan "Anayasa değişikliği"ni, sonra "Milletvekili sayısı"nı seç.' || son;
  elsif h ~ '((seçim|ülke|genel|tbmm|meclis) baraj|(^| )baraj\S*.{0,20}(%|yüzde)).{0,90}(düşür|indir|azalt|artır|arttır|çıkar|yüksel|değiş|olsun|olması|belirle|kaldır)' then
    return 'Seçim barajı serbest metinle değişmez. "Teklifin türü" kutusundan "Seçim kanunu (baraj)"nı seç.' || son;
  elsif h ~ 'cumhurbaşkan\S* görev süre\S*.{0,90}(düşür|indir|uzat|kısalt|artır|arttır|çıkar|değiş|olsun|olması|belirle|sınırla)' then
    return 'Cumhurbaşkanının görev süresi kanunla değişmez, anayasa değişikliği gerekir. "Teklifin türü" kutusundan "Anayasa değişikliği"ni, sonra "Cumhurbaşkanı görev süresi"ni seç.' || son;
  elsif h ~ '(parlamenter sistem\S*.{0,40}(geç|dön)|hükümet sistem\S*.{0,40}(değiş|geç))' then
    return 'Hükümet sistemi kanunla değişmez. Oyunda Cumhurbaşkanlığı sistemi sabittir.';
  elsif b ~ 'anayasa\S* .{0,40}değişik' or h ~ 'anayasa\S* (\(?[0-9]+\S* ?)(inci|ıncı|nci|ncı|uncu|üncü)? ?madde\S*.{0,200}(değiştirilmiştir|değiştirilerek|değiştirilsin)' or h ~ 'bu anayasa değişikliği' then
    return 'Anayasa maddeleri kanunla değişmez. "Teklifin türü" kutusundan "Anayasa değişikliği"ni seç.' || son;
  end if;
  return null;
end $f$;
revoke all on function oyun.serbest_kanun_engel(text, text) from public, anon, authenticated;

do $d$
declare d text := pg_get_functiondef('public.kanun_teklif(text,text,text,jsonb)'::regprocedure); y text;
begin
  if position('serbest_kanun_engel' in d) = 0 then
    y := replace(d, 'if p_tur = ''serbest'' then v := null;', 'if p_tur = ''serbest'' then v := null;
    if oyun.serbest_kanun_engel(b, m) is not null then raise exception ''%'', oyun.serbest_kanun_engel(b, m); end if; /*SERBEST_ANAYASA*/');
    if y = d then raise exception 'kanun_teklif çapası yok'; end if;
    execute y;
  end if;
end $d$;
