-- 22.12.2026 (#3271 Cengiz21): kısaltma/ad süren başka başvuruda ise oyuncu İngilizce "duplicate key ... kurucu_aktif_kisa" görüyordu.
-- Artık Türkçe söyler. Davet listesinde kullanıcı adının başındaki "@" ve boşluk atılır.
-- Canlıda: parti_kur_kisaltma_mesaji_20261222, kurucu_davet_ekle_at_isareti_20261222.
do $d$
declare d text := pg_get_functiondef('public.parti_kur_baslat(text,text,text,text,text[],text[])'::regprocedure); y text; z text;
begin
  if position('BASVURU_CAKISMA' in d) = 0 then
    y := replace(d, ' insert into oyun.kurucu_basvuru(kurucu,ad,', ' /*BASVURU_CAKISMA*/
 if exists(select 1 from oyun.kurucu_basvuru where durum=''bekliyor'' and lower(kisa)=lower(p_kisa)) then
   raise exception ''"%" kısaltması, kuruluşu süren başka bir parti başvurusunda kullanılıyor. Başka bir kısaltma yaz.'',p_kisa; end if;
 if exists(select 1 from oyun.kurucu_basvuru where durum=''bekliyor'' and lower(ad)=lower(p_ad)) then
   raise exception ''"%" adı, kuruluşu süren başka bir parti başvurusunda kullanılıyor. Başka bir ad yaz.'',p_ad; end if;
 insert into oyun.kurucu_basvuru(kurucu,ad,');
    if y = d then raise exception 'çapa 1 yok'; end if;
    z := replace(y, 'nick:=btrim(nick);', 'nick:=btrim(regexp_replace(nick,''^[@\s]+'',''''));');
    if z = y then raise exception 'çapa 2 yok'; end if;
    execute z;
  end if;
  d := pg_get_functiondef('public.kurucu_davet_ekle(bigint,text[])'::regprocedure);
  if position('[@\s]' in d) = 0 then
    y := replace(d, 'nick:=btrim(coalesce(nick,''''));', 'nick:=btrim(regexp_replace(coalesce(nick,''''),''^[@\s]+'',''''));');
    if y = d then raise exception 'çapa 3 yok'; end if;
    execute y;
  end if;
end $d$;
