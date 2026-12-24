-- 24.12.2026 (Destek #3522, #3533): yanıltıcı/bozuk hata metinleri. Kural ve tutar hesabı değişmez, yalnız metin.
-- 1) Genel kurul temettüsü: saklı günlük kâr payı hakları yüzünden 0 çıkan şirkete neden ve yol söylenir.
select oyun.yama_tek('public.genel_kurul_ac(bigint,text,jsonb)'::regprocedure, 'temettu_hak_20261224',
  array[$a$    if v_dagit < 1000 then
$a$],
  array[$b$    if v_dagit < 1000 and exists (select 1 from oyun.eko_isletmeler e where e.sirket_id = s.id) /* temettu_hak_20261224 */
       and coalesce((select sum(h.hak - h.cekilen) from oyun.eko_ortak_gunluk_hak h where h.sirket_id = s.id), 0) >= 1000
       and s.kasa - s.sermaye - v_borc >= 1000 then
      raise exception 'Şu an toplu temettü dağıtılamaz: kasadaki kârın tamamı ortakların günlük kâr payı haklarına ayrılmış. Payını şuradan çekebilirsin: Şirketlerim › Vergiler ve Günlük Kâr Payı › Şahsi cüzdanıma kâr çek. (Kasa: % ₺ · Sermaye: % ₺ · Kredi borcu: % ₺)',
        oyun.tl(s.kasa), oyun.tl(s.sermaye), oyun.tl(v_borc);
    end if;
    if v_dagit < 1000 then
$b$], array[1]);

-- 2) Kâr payı dağıtımı: aynı durumun yol göstermeyen metni
select oyun.yama_tek('public.sirket_kar_payi(bigint,numeric)'::regprocedure, 'kar payını şuradan',
  array['Gunluk ortak haklari sakli. Sadece onceki birikmis dagitilabilir kâr toplu dagitilabilir.'],
  array['Bu para ortakların günlük kâr payı haklarına ayrılmış, toplu dağıtılamaz. Günlük kar payını şuradan çekebilirsin: Şirketlerim › Vergiler ve Günlük Kâr Payı › Şahsi cüzdanıma kâr çek.'],
  array[1]);

-- 3) A.Ş. dönüşümü: "200.000s ₺" yazım hatası
select oyun.yama_tek('public.sirket_as_donustur(bigint)'::regprocedure, 'şu an % ₺',
  array['şu an %s ₺'], array['şu an % ₺'], array[1]);
