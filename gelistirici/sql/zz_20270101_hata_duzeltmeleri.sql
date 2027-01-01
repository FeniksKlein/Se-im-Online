-- 01.01.2027 · İstemci hata listesinden çıkan iki sunucu düzeltmesi (oyun kuralı değişmez).
-- 1) Kitaplar: bitmiş imza günlerinin yalnız son 12'si gönderilir (ekran 8 gösteriyor; her açılışta 1.400'ü, 740 KB gidiyordu).
select oyun.yama_tek('oyun.kitap_rekabet_asil()'::regprocedure, 'imza_son12_20270101',
  array[$a$(e.durum = 'bitti' and e.bitis > t - interval '14 days')$a$],
  array[$b$/*imza_son12_20270101*/ e.id in (select b.id from oyun.kitap_imza_gunu b where b.durum = 'bitti' and b.bitis > t - interval '14 days' order by b.bitis desc limit 12)$b$],
  array[1]);
-- 2) Ticaret Odası: iki oyuncu aynı anda açınca "oda_uye_pkey" çakışması ekranı açtırmıyordu.
select oyun.yama_tek('oyun.oda_uye_esitle()'::regprocedure, 'oda_cakisma_20270101',
  array[$a$not exists (select 1 from oyun.oda_uye u where u.sirket_id = s.id);$a$],
  array[$b$not exists (select 1 from oyun.oda_uye u where u.sirket_id = s.id)
    on conflict (sirket_id) do nothing; /*oda_cakisma_20270101*/$b$],
  array[1]);
