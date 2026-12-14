-- 15.12.2026 · Yüksek Mahkeme: başkanın oyu 1,1, üyelerin oyu 1 (Ercan).
-- Kural: başkan ile bir üye farklı düşünürse başkanın dediği olur; iki üye birlikte başkana karşıysa
-- başkanın aleyhine karar çıkar. Başkan = Cumhurbaşkanının atadığı üye (mahkeme_uye.kaynak = 'cb').
-- Eski sorun (#364): başkan tazminat, Meclis üyesi beraat dedi, üçüncü üye oy vermedi; süre dolunca
-- oy vermeyen üye "beraat" sayıldı ve beraat çıktı. Artık oy vermeyen üye kimsenin lehine sayılmaz;
-- karar verilen oylardan, ağırlıkla çıkar.
-- Yalnız fonksiyonlar değişir; oyuncu verisi değişmez. İstinaf heyeti (moderatörler) bu kuraldan etkilenmez.

create or replace function oyun.mahkeme_oy_agirlik(u uuid)
 returns numeric
 language sql
 stable
 set search_path to ''
as $function$
  select case when exists (select 1 from oyun.mahkeme_uye m where m.user_id = u and m.kaynak = 'cb') then 1.1 else 1.0 end
$function$;

create or replace function oyun.adliye_oy_say(p_dava bigint, t timestamp with time zone)
 returns boolean
 language plpgsql
 set search_path to ''
as $function$
declare d oyun.adliye_davalar; heyet uuid[]; r record;
 bitis timestamptz; v_hakim uuid; v_ger text; toplam numeric;
begin
 select * into d from oyun.adliye_davalar where id=p_dava for update;
 if d.durum<>'acik' then return false; end if;
 heyet:=oyun.dava_heyeti(d);
 if cardinality(heyet)=0 then return false; end if;
 -- Heyetin toplam oy ağırlığı (başkan 1,1 + üyeler 1'er). Karar için yarısından fazlası gerekir.
 select coalesce(sum(oyun.mahkeme_oy_agirlik(u)),0) into toplam from unnest(heyet) u;
 select o.karar,coalesce(o.tazminat_tutar,0) tutar,
  coalesce(o.musadere_tutar,0) musadere_tutar,o.musadere_sorumlu,o.musadere_sirket,
  count(*) n, sum(oyun.mahkeme_oy_agirlik(o.uye)) w, min(o.zaman) ilk into r from oyun.adliye_karar_oy o
  where o.dava_id=d.id and o.uye=any(heyet)
  group by o.karar,coalesce(o.tazminat_tutar,0),coalesce(o.musadere_tutar,0),o.musadere_sorumlu,o.musadere_sirket
  order by sum(oyun.mahkeme_oy_agirlik(o.uye)) desc,min(o.zaman) limit 1;
 if r.karar is null or r.w*2<=toplam then return false; end if;
 select o.uye,o.gerekce into v_hakim,v_ger from oyun.adliye_karar_oy o
  where o.dava_id=d.id and o.karar=r.karar
   and coalesce(o.tazminat_tutar,0)=r.tutar
   and coalesce(o.musadere_tutar,0)=r.musadere_tutar
   and o.musadere_sorumlu is not distinct from r.musadere_sorumlu
   and o.musadere_sirket is not distinct from r.musadere_sirket
   and o.uye=any(heyet) order by oyun.mahkeme_oy_agirlik(o.uye) desc, o.zaman limit 1;
 update oyun.adliye_davalar set durum='karar',karar=r.karar,ilk_karar=r.karar,
  gerekce=v_ger,hakim=v_hakim,karar_at=t,
  tazminat_tutar=case when r.karar in ('tazminat','para_tutar') then r.tutar else null end,
  kesin=false,istinaf_son=t+make_interval(hours=>(select istinaf_saat from oyun.mahkeme_ayar))
  where id=d.id returning * into d;
 if r.karar='musadere' then
  insert into oyun.adliye_musadere(dava_id,sorumlu,sirket_id,tutar,aciklama)
   values(d.id,r.musadere_sorumlu,r.musadere_sirket,r.musadere_tutar,v_ger)
   on conflict(dava_id) do nothing;
 end if;
 bitis:=oyun.adliye_hafif_ceza(d,t);
 update oyun.adliye_davalar set ceza_bitis=bitis where id=d.id;
 perform oyun.bildir(x.id,format('Adliye #%s karari: %s. Istinaf yolu acik.',d.id,
   case when r.karar='tazminat' then format('davacı kazandı, %s TL tazminat',r.tutar) else r.karar end),t)
   from (select d.davaci id union select d.davali where d.davali is not null) x;
 perform oyun.adliye_duyur(v_hakim,
  format('Yuksek Mahkeme #%s: %s davasinda karar "%s" (%s/%s oy). Istinaf yolu acik. #Adliye',
   d.id,d.tur,r.karar,r.n,cardinality(heyet)),array['adliye'],t);
 return true;
end $function$;

create or replace function oyun.adliye_sure_doldu(p_dava bigint, t timestamp with time zone)
 returns text
 language plpgsql
 set search_path to ''
as $function$
declare d oyun.adliye_davalar; heyet uuid[]; nh int; oylar int; r record; kum numeric:=0; verilen numeric:=0;
 sec record; v_hakim uuid; v_ger text; ozet text; bitis timestamptz; bulundu boolean:=false; tum boolean;
begin
 select * into d from oyun.adliye_davalar where id=p_dava for update;
 if d.id is null or d.durum<>'acik' then return null; end if;
 if d.bozma_iade then return oyun.adliye_iade_sonuc(d.id,t); end if;
 heyet:=oyun.dava_heyeti(d); nh:=cardinality(heyet);
 if nh=0 then
  update oyun.adliye_davalar set karar_son=t+make_interval(hours=>(select karar_saat from oyun.mahkeme_ayar)) where id=d.id;
  return 'heyet_yok';
 end if;
 if oyun.adliye_oy_say(d.id,t) then return 'karar'; end if;
 select count(*), coalesce(sum(oyun.mahkeme_oy_agirlik(o.uye)),0) into oylar, verilen
   from oyun.adliye_karar_oy o where o.dava_id=d.id and o.uye=any(heyet);
 tum := oylar>=nh;
 if not d.karar_uzatildi and not tum then
  update oyun.adliye_davalar set karar_son=t+interval '24 hours', karar_uzatildi=true, karar_hatirlatildi=false where id=d.id;
  perform oyun.bildir(u,format('Yüksek Mahkeme: Adliye #%s için karar süresi doldu ve heyet çoğunluğu aynı görüşte birleşmedi. 24 saat ek süre verildi; ek süre de dolarsa karar verilen oylardan çıkacak (başkanın oyu 1,1, üyelerin oyu 1 sayılır).',d.id),t)
   from unnest(heyet) u;
  perform oyun.olay('adliye',format('Adliye #%s süresinde karara bağlanamadı; mahkemeye 24 saat ek süre verildi.',d.id),null,null,t);
  return 'uzatildi';
 end if;
 if oylar=0 then
  v_ger:='Yüksek Mahkeme ek süre dahil hiç oy kullanmadığı için dosya karara bağlanamadı. Dava düştü, harç iade edildi. Davacı aynı iddiayla yeniden dava açabilir.';
  update oyun.adliye_davalar set durum='karar',karar='dusme',ilk_karar='dusme',karar_at=t,kesin=false,gerekce=v_ger where id=d.id;
  perform oyun.adliye_kesinlestir(d.id,t);
  perform oyun.olay('adliye',format('Adliye #%s: mahkeme ek süre dahil oy kullanmadığı için dava düştü.',d.id),null,null,t);
  return 'dusme';
 end if;
 -- Yalnız VERİLEN oylar sayılır (oy vermeyen üye kimsenin lehine sayılmaz). Başkanın oyu 1,1.
 -- En ağır görüşten başlayarak oylar, verilen ağırlığın yarısını geçene kadar bir sonrakine eklenir (CMK m.229/3).
 -- Böylece başkan + 1 üye ya da 2 üye birlikte karar verir; tek başına kalan başkan, tek bir üyeye karşı üstün gelir.
 for r in
  select o.karar, coalesce(o.tazminat_tutar,0) tutar, coalesce(o.musadere_tutar,0) mtutar, o.musadere_sorumlu msor, o.musadere_sirket msir,
         count(*)::int n, sum(oyun.mahkeme_oy_agirlik(o.uye)) w
    from oyun.adliye_karar_oy o where o.dava_id=d.id and o.uye=any(heyet)
   group by 1,2,3,4,5
   order by oyun.adliye_karar_agirlik(o.karar) desc, coalesce(o.tazminat_tutar,0) desc, coalesce(o.musadere_tutar,0) desc
 loop
  kum:=kum+r.w;
  if kum*2>verilen then sec:=r; bulundu:=true; exit; end if;
 end loop;
 if not bulundu then return null; end if;
 select o.uye,o.gerekce into v_hakim,v_ger from oyun.adliye_karar_oy o
  where o.dava_id=d.id and o.uye=any(heyet) and o.karar=sec.karar and coalesce(o.tazminat_tutar,0)=sec.tutar and coalesce(o.musadere_tutar,0)=sec.mtutar
    and o.musadere_sorumlu is not distinct from sec.msor and o.musadere_sirket is not distinct from sec.msir
  order by oyun.mahkeme_oy_agirlik(o.uye) desc, o.zaman limit 1;
 select string_agg(format('%s%s: %s',oyun.kad(o.uye),case when oyun.mahkeme_oy_agirlik(o.uye)>1 then ' (başkan)' else '' end,o.karar),', ' order by o.zaman)
   into ozet from oyun.adliye_karar_oy o where o.dava_id=d.id and o.uye=any(heyet);
 v_ger:=case when tum then
     format('Heyetin tamamı oy kullandı (%s/%s üye — %s) ancak aynı görüşte çoğunluk oluşmadı. Başkanın oyu 1,1, üyelerin oyu 1 sayılarak CMK m.229/3 gereği en aleyhe oy, çoğunluk oluşuncaya kadar kendisine en yakın oya eklendi.',oylar,nh,ozet)
   else
     format('Karar süresi (ek süre dahil) doldu; %s/%s üye oy kullandı (%s). Oy kullanmayan üye hesaba katılmadı; verilen oylar başkanın oyu 1,1, üyelerin oyu 1 sayılarak değerlendirildi (başkan ile bir üye ayrıştığında başkanın görüşü üstün gelir).',oylar,nh,ozet)
   end
   || case when v_ger is not null then E'\n\n'||v_ger else '' end;
 update oyun.adliye_davalar set durum='karar',karar=sec.karar,ilk_karar=sec.karar,gerekce=v_ger,hakim=v_hakim,karar_at=t,
   tazminat_tutar=case when sec.karar in ('tazminat','para_tutar') then sec.tutar end,kesin=false,
   istinaf_son=t+make_interval(hours=>(select istinaf_saat from oyun.mahkeme_ayar))
  where id=d.id returning * into d;
 if sec.karar='musadere' then
  insert into oyun.adliye_musadere(dava_id,sorumlu,sirket_id,tutar,aciklama) values(d.id,sec.msor,sec.msir,sec.mtutar,v_ger) on conflict(dava_id) do nothing;
 end if;
 bitis:=oyun.adliye_hafif_ceza(d,t);
 update oyun.adliye_davalar set ceza_bitis=bitis where id=d.id;
 perform oyun.bildir(x.id,format('Adliye #%s karari: %s. Istinaf yolu acik.',d.id,
   case when sec.karar='tazminat' then format('davacı kazandı, %s TL tazminat',sec.tutar) else sec.karar end),t)
  from (select d.davaci id union select d.davali where d.davali is not null) x;
 perform oyun.adliye_duyur(v_hakim,format('Yuksek Mahkeme #%s: %s davasinda karar "%s" (%s; başkan oyu 1,1). Istinaf yolu acik. #Adliye',
   d.id,d.tur,sec.karar,case when tum then 'heyet oylari ayristi' else 'sure doldu' end),array['adliye'],t);
 return 'karar';
end $function$;
