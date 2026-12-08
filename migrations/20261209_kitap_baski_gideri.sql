-- 09.12.2026 (destek #1691): kitap baskı gideri şirket hareketlerinde kitap adı ve adediyle yazar ("Diğer kasa çıkışı" yerine).
-- Satır yalnız sirket_kasa_log'a yazılır; kâr, vergi, kredi ve taban maaş hesapları değişmez.
do $yama$
declare d text; y text;
begin
  if to_regprocedure('public.uc_kitap_islem(text,bigint,jsonb)') is null then return; end if;
  d := pg_get_functiondef('public.uc_kitap_islem(text,bigint,jsonb)'::regprocedure);
  if position('/*BASKI_SATIRI*/' in d) = 0 then
    y := replace(d, $a$    if not found then raise exception 'Baskı gideri için kasa yetersiz'; end if;$a$,
$b$    if not found then raise exception 'Baskı gideri için kasa yetersiz'; end if;
    /*BASKI_SATIRI*/ insert into oyun.sirket_kasa_log(sirket_id, zaman, saat, kaynak, tutar, adet, aciklama)
      values (s.id, t, date_trunc('hour', t), 'kitap_baski:' || k.id || ':' || extract(epoch from clock_timestamp())::text, -expense, 1,
        format('%s: «%s», %s adet × %s ₺ fiyatın %%40''ı', case p_islem when 'yenibaski' then 'Yeni baskı gideri' else 'İlk baskı gideri' end, k.baslik, qty, oyun.tl(price)));$b$);
    if y = d then raise exception 'yama tutmadı'; end if;
    execute y;
  end if;
  insert into oyun.sirket_kasa_kaynak(fn, loglar) values ('public.uc_kitap_islem', true) on conflict (fn) do update set loglar = true;
  update oyun.sirket_kasa_log set aciklama = 'Kitap baskı gideri' where kaynak = 'public.uc_kitap_islem:-' and aciklama = 'Diğer kasa çıkışı';
end $yama$;
