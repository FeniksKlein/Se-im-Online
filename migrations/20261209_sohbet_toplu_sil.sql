-- =====================================================================
--  09.12.2026 · 2026.12.09-13  ÖZEL SOHBETLERİ LİSTEDEN SİLME (tek tek ve toplu)
--  İstek (Ercan): "Oyunda özel mesajları, kişilerle sohbetleri silme özelliği gelsin."
--
--  04.12'de gelen "Konuşmayı sil" yalnız konuşmanın içindeki ⋯ menüsündeydi; oyuncular bulamıyordu.
--  Bu yama, gelen kutusu listesinden seçilen konuşmaları TEK ÇAĞRIDA siler:
--    · ozel_sohbetler_sil(p_kadlar text[]) — en çok 200 kişi; her konuşma YALNIZ çağıranın kutusundan kalkar
--      (gonderen_sildi / alici_sildi, okunmamışlar okundu sayılır). Karşı taraf görmeye devam eder.
--    · Satırlar silinmez: şikâyet/moderasyon kanıtı 30 günlük saklama süresince kalır (04.12 kuralıyla aynı).
--    · Yeni mesaj gelince konuşma yeniden açılır.
--  Yük: kullanıcı adları tek sorguda (profiller_kad_tekil dizini) çözülür; güncellemeler ozel_gonderen /
--  ozel_alici dizinleriyle yalnız çağıranın satırlarına dokunur. Aynı oyuncunun eşzamanlı çağrıları kilitle sıraya girer.
-- =====================================================================

create or replace function public.ozel_sohbetler_sil(p_kadlar text[])
 returns jsonb
 language plpgsql
 security definer
 set search_path to ''
as $function$
declare p oyun.profiller := oyun.profilim(); ids uuid[]; n1 int; n2 int;
begin
  if p.id is null then raise exception 'Oturum bulunamadı.'; end if;
  if p_kadlar is null or coalesce(array_length(p_kadlar, 1), 0) = 0 then raise exception 'Silinecek konuşma seçilmedi.'; end if;
  if array_length(p_kadlar, 1) > 200 then raise exception 'Tek seferde en çok 200 konuşma silinebilir.'; end if;
  perform pg_advisory_xact_lock(hashtext('ozel_kutu_bosalt'), hashtext(p.id::text));
  select coalesce(array_agg(distinct pr.id), '{}') into ids
    from oyun.profiller pr
   where lower(pr.kad) in (select lower(btrim(x)) from unnest(p_kadlar) x where x is not null)
     and pr.id <> p.id;
  if coalesce(array_length(ids, 1), 0) = 0 then raise exception 'Seçilen oyuncular bulunamadı.'; end if;
  update oyun.ozel set gonderen_sildi = true where gonderen = p.id and alici = any(ids) and not gonderen_sildi;
  get diagnostics n1 = row_count;
  update oyun.ozel set alici_sildi = true, okundu = true where alici = p.id and gonderen = any(ids) and not alici_sildi;
  get diagnostics n2 = row_count;
  perform oyun.canli_sinyal('kutu:' || p.id::text);
  return jsonb_build_object('tamam', true, 'silinen', n1 + n2, 'konusma', array_length(ids, 1));
end $function$;

revoke all on function public.ozel_sohbetler_sil(text[]) from public, anon;
grant execute on function public.ozel_sohbetler_sil(text[]) to authenticated;
