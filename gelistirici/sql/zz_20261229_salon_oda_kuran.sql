-- 29.12.2026 · Oyun Salonu odaları: odayı kuran yanlışlıkla düşmez
-- Hata (halilmutlu): "5. kişi gelince oyun kendiliğinden başlıyor ve ilk kişiyi atıyor". Oda 428'de kuran (CELAL) başka odaya dokununca
-- sormadan kendi odasından çıkarıldı, sahiplik EN SON gelene geçti, o da hemen başlattı.
-- 1) po_kuran_bekler: içeride bekleyen varken kuran hiçbir oyuna geçemez (parti odaları, tavla, satranç, ikili oyunlar).
-- 2) po_ayril: kuran gerçekten çıkarsa oda, son 60 saniyede görünenlerden İLK oturana geçer.
-- Bu dosya parti_oyunlari, satranc, ikili_oyunlar ve alti_oyun'dan SONRA çalışmalı; aşağıdaki işlevlerin SON hâli buradadır.
-- Canlı migrationlar: salon_oda_kuran_yanlislikla_ayrilmasin_20261229, salon_oda_kuran_butun_oyunlar_20261229.

CREATE OR REPLACE FUNCTION oyun.po_kuran_bekler(u uuid)
 RETURNS void
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
begin
  -- odayı kuran, içeride bekleyen varken hiçbir oyuna yanlışlıkla geçemez
  if exists (select 1 from oyun.po_oda q join oyun.po_uye y on y.oda_id = q.id where q.durum = 'bekliyor' and q.sahip = u and y.user_id is not null and y.user_id <> u) then
    raise exception 'Kurduğun odada seni bekleyen oyuncular var. Başka odaya geçmek için önce o odadan çık.'; end if;
end $function$;

CREATE OR REPLACE FUNCTION oyun.po_girebilir_oz(p oyun.profiller)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare o record;
begin
  perform pg_advisory_xact_lock(hashtextextended('po:' || p.id, 0));
  if oyun.mod_kisit_aktif(p.id, 'sustur') or coalesce(p.susturma_bitis > oyun.simdi(), false) or oyun.gozalti_aktif(p.id) is not null then raise exception 'Şu an yazı yazamadığın için bu oyunu oynayamazsın. İzleyebilirsin.'; end if;
  if exists (select 1 from oyun.kht_masa where durum = 'oyunda' and p.id in (a, b)) then raise exception 'Süren bir tavla maçın var. Önce onu bitir.'; end if;
  select q.id, q.durum into o from oyun.po_uye y join oyun.po_oda q on q.id = y.oda_id where y.user_id = p.id and y.acik limit 1;
  if o.durum = 'oyunda' then raise exception 'Süren bir oyunun var. Önce ona dön.'; elsif o.id is not null then
    -- odayı kuran, içeride bekleyen varken başka odaya geçip arkadaşlarını yalnız bırakmasın
    if exists (select 1 from oyun.po_oda q join oyun.po_uye y on y.oda_id = q.id where q.id = o.id and q.sahip = p.id and y.user_id is not null and y.user_id <> p.id) then raise exception 'Kurduğun odada seni bekleyen oyuncular var. Başka odaya geçmek için önce o odadan çık.'; end if;
    perform oyun.po_ayril(o.id, p.id); end if;
end $function$;

CREATE OR REPLACE FUNCTION oyun.kht_bos(u uuid)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$ begin perform oyun.po_kuran_bekler(u); perform oyun.stc_birak(u); perform oyun.ikm_birak(u); perform oyun.kht_bos_oz(u); end $function$;

CREATE OR REPLACE FUNCTION oyun.stc_bos(p oyun.profiller)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare o record;
begin
  perform oyun.po_kuran_bekler(p.id);
  if exists (select 1 from oyun.stc_masa where durum in ('bekliyor','oyunda') and p.id in (a, b)) then raise exception 'Zaten bir satranç masandasın. Önce o masayı bitir ya da kalk.'; end if;
  if oyun.salon_mesgul(p.id) then raise exception 'Süren bir oyunun var. Önce onu bitir.'; end if;
  if not (select yeni_masa from oyun.kht_ayar where id) or oyun.yuk_seviye() >= 2 then raise exception 'Seçim yoğunluğu nedeniyle kısa süre yeni masa açılmıyor. Birazdan yeniden dene.'; end if;
  -- öteki oyunlarda bekleyen odası varsa kapanır
  if to_regprocedure('oyun.ikm_birak(uuid)') is not null then execute 'select oyun.ikm_birak($1)' using p.id; end if;   -- dama, amiral battı, adam asmaca (zz_20261228_ikili_oyunlar.sql)
  for o in update oyun.kht_masa set durum = 'iptal', bitis = clock_timestamp(), n = n + 1 where durum = 'bekliyor' and a = p.id returning id loop perform oyun.kht_sinyal(o.id, true); end loop;
  for o in select y.oda_id id from oyun.po_uye y join oyun.po_oda q on q.id = y.oda_id where y.user_id = p.id and y.acik and q.durum = 'bekliyor' loop perform oyun.po_ayril(o.id, p.id); end loop;
end $function$;

CREATE OR REPLACE FUNCTION oyun.ikm_bos(p oyun.profiller)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare o record;
begin
  perform oyun.po_kuran_bekler(p.id);
  if exists (select 1 from oyun.ikm_masa where durum in ('bekliyor','oyunda') and p.id in (a, b)) then raise exception 'Zaten bir masadasın. Önce o oyunu bitir ya da odanı kapat.'; end if;
  if oyun.salon_mesgul(p.id) then raise exception 'Süren bir oyunun var. Önce onu bitir.'; end if;
  if not (select yeni_masa from oyun.kht_ayar where id) or oyun.yuk_seviye() >= 2 then raise exception 'Seçim yoğunluğu nedeniyle kısa süre yeni masa açılmıyor. Birazdan yeniden dene.'; end if;
  perform oyun.stc_birak(p.id);
  for o in update oyun.kht_masa set durum = 'iptal', bitis = clock_timestamp(), n = n + 1 where durum = 'bekliyor' and a = p.id returning id loop perform oyun.kht_sinyal(o.id, true); end loop;
  for o in select y.oda_id id from oyun.po_uye y join oyun.po_oda q on q.id = y.oda_id where y.user_id = p.id and y.acik and q.durum = 'bekliyor' loop perform oyun.po_ayril(o.id, p.id); end loop;
end $function$;

CREATE OR REPLACE FUNCTION oyun.po_ayril(p_oda bigint, u uuid)
 RETURNS oyun.po_oda
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare o oyun.po_oda; y uuid;
begin
  select * into o from oyun.po_oda where id = p_oda for update;
  if o.durum = 'bekliyor' then
    delete from oyun.po_uye where oda_id = o.id and user_id = u;
    if not exists (select 1 from oyun.po_uye where oda_id = o.id and user_id is not null) then o.durum := 'iptal'; o.bitis := clock_timestamp();
    elsif o.sahip = u then select user_id into y from oyun.po_uye where oda_id = o.id and user_id is not null order by (son > clock_timestamp() - interval '60 seconds') desc, koltuk limit 1; o.sahip := y; end if;
    o.rev := o.rev + 1; perform oyun.po_kaydet(o); perform oyun.po_sinyal(o.id, true);
  elsif o.durum = 'oyunda' then
    update oyun.po_uye set acik = false where oda_id = o.id and user_id = u and acik;
    if found then o.rev := o.rev + 1; perform oyun.po_kaydet(o); if oyun.po_uyanik(o.id) = 0 and not exists (select 1 from oyun.po_uye where oda_id = o.id and acik and user_id is not null) then o.son_at := clock_timestamp(); o := oyun.po_ilerle(o); else o := oyun.po_yokla(o); end if; end if;
  end if;
  return o;
end $function$;

revoke all on function oyun.po_kuran_bekler(uuid) from public;
