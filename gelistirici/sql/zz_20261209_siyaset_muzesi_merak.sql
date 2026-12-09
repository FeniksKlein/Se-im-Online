-- =====================================================================
--  09.12.2026 · 2026.12.09-22  SİYASET MÜZESİ: İLKLER, REKORLAR VE "BUNLARI BİLİYOR MUYDUNUZ?"
--  İstek (Ercan): ilkler ve rekorlar da salonlar gibi şaşırtıcı, ilginç, merak uyandırıcı olsun.
--
--  · İlkler 7'den 17'ye çıkar; her eserin yanında merak uyandıran bir "not" (ör. sandığa ilk oyu atan seçmen —
--    oyunu kime verdiği sır kalır; ilk kanunun tekliften kaç günde yürürlüğe girdiği).
--  · Rekorlar 7'den 19'a çıkar ve dört kanada ayrılır: Devlet, Meclis, Meydan, Ekonomi ve Kültür.
--    (kürsünün sesi, siyasetin gezgini, en kalabalık miting, kıl payı kanun, oy birliği, kesintisiz devam serisi,
--    kayıttan makama en hızlı yükseliş, en çok satan kitap, en çok izlenen yayın, en yüksek müzayede peyi...)
--  · "Merak Kabinesi": ülkenin hafızasından şaşırtıcı sayılar (gece kuşları oranı, ülkenin en hareketli saati,
--    en çok kullanılan tepki, geri çekilen kanunlar, sandığa atılan oylar...).
--  · Hepsi var olan kayıtlardan hesaplanır, yeni veri tutulmaz. Önbelleği 10 dakikada bir 'muze-onbellek' görevi tazeler;
--    oyuncu müzeyi açarken hesap beklemez (1000 oyuncu aynı anda açsa da tek okuma).
--    Rekorlarda yasaklı hesaplar yer almaz. Oy gizliliği korunur (kimin kime oy verdiği asla gösterilmez).
-- =====================================================================

create or replace function oyun.muze_merak() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare
  tz constant text := 'Europe/Istanbul';
  ilk jsonb := '[]'::jsonb; rek jsonb := '[]'::jsonb; mer jsonb := '[]'::jsonb;
  r record; n bigint; n2 bigint; t timestamptz; oyuncu bigint;
begin
  select count(*) into oyuncu from oyun.profiller where not yasakli;

  -- ============================ İLKLER (8-17) ============================
  select p.id, p.olusturma into r from oyun.profiller p order by p.olusturma, p.id limit 1;
  if found then ilk := ilk || jsonb_build_object('sira', 8, 'ikon', 'kimlik', 'baslik', 'Ülkenin 1 numaralı vatandaşı', 'ne', 'Vatandaşlık No 000001',
      'zaman', r.olusturma, 'kisi', oyun.muze_kisi(r.id),
      'not', 'Ülke kapılarını açtığında ilk adımı atan kişi. Saat ' || to_char(r.olusturma at time zone tz, 'HH24:MI') || '; bugün ' || oyun.tl(oyuncu) || ' vatandaş onun izinden yürüdü.'); end if;

  select o.secmen, o.zaman, s.oy_bas into r from oyun.oylar o join oyun.secimler s on s.id = o.secim_id order by o.zaman limit 1;
  if found then ilk := ilk || jsonb_build_object('sira', 9, 'ikon', 'sandik', 'baslik', 'Sandığa ilk oyu atan seçmen', 'ne', 'Ülkenin ilk oy pusulası',
      'zaman', r.zaman, 'kisi', oyun.muze_kisi(r.secmen),
      'not', case when r.oy_bas is not null and r.zaman >= r.oy_bas
                  then case when r.zaman - r.oy_bas < interval '1 minute' then 'Sandıklar açılır açılmaz, ilk dakika dolmadan. ' else 'Sandıklar açıldıktan yalnızca ' || floor(extract(epoch from (r.zaman - r.oy_bas)) / 60)::int || ' dakika sonra. ' end
                  else '' end || 'Oyunu kime verdiği ise sonsuza dek sır olarak kalacak.'); end if;

  select m.user_id, m.bas, m.baslik, i.ad il, (select count(*) from oyun.miting_katilim k where k.miting_id = m.id) kat into r
    from oyun.mitingler m left join oyun.iller i on i.id = m.il_id
   where exists (select 1 from oyun.miting_katilim k where k.miting_id = m.id) order by m.bas limit 1;
  if found then ilk := ilk || jsonb_build_object('sira', 10, 'ikon', 'miting', 'baslik', 'Meydanlarda ilk miting', 'ne', coalesce(nullif(btrim(r.baslik), ''), 'Halk buluşması'),
      'zaman', r.bas, 'kisi', oyun.muze_kisi(r.user_id), 'not', coalesce(r.il || ' meydanı. ', '') || r.kat || ' yurttaş o gün oradaydı.'); end if;

  select s.user_id, s.kullanildi into r from oyun.meclis_soz s where s.durum = 'kullanildi' and s.kullanildi is not null order by s.kullanildi limit 1;
  if found then ilk := ilk || jsonb_build_object('sira', 11, 'ikon', 'kursu', 'baslik', 'Meclis kürsüsüne ilk çıkan', 'ne', 'Genel Kurul''da ilk söz',
      'zaman', r.kullanildi, 'kisi', oyun.muze_kisi(r.user_id), 'not', 'O günden bu yana kürsüden ' || (select count(*) from oyun.meclis_soz where durum = 'kullanildi') || ' konuşma yapıldı.'); end if;

  select k.yazar, k.yayin, k.baslik, k.satilan into r from oyun.uc_kitap k where k.yayin is not null order by k.yayin limit 1;
  if found then ilk := ilk || jsonb_build_object('sira', 12, 'ikon', 'kitap', 'baslik', 'Ülkenin ilk basılan kitabı', 'ne', r.baslik,
      'zaman', r.yayin, 'kisi', oyun.muze_kisi(r.yazar), 'not', 'Bugüne dek ' || oyun.tl(coalesce(r.satilan, 0)) || ' adet satıldı.'); end if;

  select g.user_id, g.zaman, g.makam into r from oyun.parti_gecis g where g.makam ilike '%milletvekilliği%' order by g.zaman limit 1;
  if found then ilk := ilk || jsonb_build_object('sira', 13, 'ikon', 'gecis', 'baslik', 'Parti değiştiren ilk milletvekili', 'ne', initcap(split_part(r.makam, ' ', 1)) || ' Milletvekili',
      'zaman', r.zaman, 'kisi', oyun.muze_kisi(r.user_id),
      'not', 'Rozeti değiştiren ilk sıra arkadaşı. Ardından ' || (select count(*) - 1 from oyun.parti_gecis where makam ilike '%milletvekilliği%') || ' vekil daha aynı yolu izledi.'); end if;

  select k.baslik, coalesce(k.israr_bit, k.cb_bit, k.sonuc_at) z into r from oyun.kanunlar k where k.veto_gerekce is not null order by coalesce(k.cb_bit, k.sonuc_at, k.teklif_at) limit 1;
  if found then ilk := ilk || jsonb_build_object('sira', 14, 'ikon', 'veto', 'baslik', 'Cumhurbaşkanının geri gönderdiği ilk kanun', 'ne', r.baslik,
      'zaman', r.z, 'not', 'Meclis''in kabul ettiği kanun, Cumhurbaşkanlığından "bir kez daha görüşülsün" notuyla geri döndü. Bugüne dek ' || (select count(*) from oyun.kanunlar where veto_gerekce is not null) || ' kanun aynı kaderi paylaştı.'); end if;

  select p.baslik, p.sunucu, coalesce(p.gercek_bas, p.bas) z, p.zirve into r from oyun.tv_program p where p.gercek_bas is not null order by p.gercek_bas limit 1;
  if found then ilk := ilk || jsonb_build_object('sira', 15, 'ikon', 'tv', 'baslik', 'Ekranlara çıkan ilk yayın', 'ne', r.baslik,
      'zaman', r.z, 'kisi', oyun.muze_kisi(r.sunucu), 'not', 'Ülkenin ilk canlı yayını' || case when coalesce(r.zirve, 0) > 0 then '; aynı anda ' || r.zirve || ' kişi izledi.' else '.' end); end if;

  select e.ad, e.zaman, e.user_id, i.ad il into r from oyun.hayir_eser e left join oyun.iller i on i.id = e.il_id order by e.zaman limit 1;
  if found then ilk := ilk || jsonb_build_object('sira', 16, 'ikon', 'cesme', 'baslik', 'Ülkenin ilk hayır eseri', 'ne', r.ad,
      'zaman', r.zaman, 'kisi', oyun.muze_kisi(r.user_id), 'not', coalesce(r.il || ' ilinde, ', '') || 'adı kalıcı olarak taşa kazındı.'); end if;

  select k.baslik, k.sonuc_at into r from oyun.kanunlar k where k.durum = 'aym_iptal' order by k.sonuc_at nulls last limit 1;
  if found then ilk := ilk || jsonb_build_object('sira', 17, 'ikon', 'terazi', 'baslik', 'Anayasa Mahkemesinin iptal ettiği ilk kanun', 'ne', r.baslik,
      'zaman', r.sonuc_at, 'not', 'Yürürlüğe girdi, fakat Anayasa''ya aykırı bulunarak yürürlükten kaldırıldı.'); end if;

  -- ============================ REKORLAR (8-19) ============================
  -- MECLİS
  select s.user_id, count(*) c into r from oyun.meclis_soz s join oyun.profiller p on p.id = s.user_id and not p.yasakli
   where s.durum = 'kullanildi' group by s.user_id order by 2 desc, min(s.kullanildi) limit 1;
  if found then rek := rek || jsonb_build_object('sira', 8, 'grup', 'meclis', 'baslik', 'Kürsünün sesi', 'alt', 'Meclis kürsüsüne en çok çıkan', 'deger', r.c || ' konuşma', 'kisi', oyun.muze_kisi(r.user_id)); end if;

  select k.baslik, x.kabul, x.ret into r from oyun.kanunlar k
    join (select o.kanun_id, count(*) filter (where o.oy = 'kabul') kabul, count(*) filter (where o.oy = 'ret') ret from oyun.kanun_oylari o where o.asama = 'ilk' group by o.kanun_id) x on x.kanun_id = k.id
   where k.durum = 'yururlukte' and x.kabul > x.ret order by x.kabul - x.ret, x.kabul desc limit 1;
  if found then rek := rek || jsonb_build_object('sira', 9, 'grup', 'meclis', 'baslik', 'En çekişmeli oylama', 'alt', 'Yürürlüğe girenler içinde en az farkla kabul edilen', 'deger', (r.kabul - r.ret) || ' oy farkla',
      'ne', r.baslik || ' (' || r.kabul || ' kabul, ' || r.ret || ' ret)'); end if;

  select k.baslik, x.kabul, x.ret into r from oyun.kanunlar k
    join (select o.kanun_id, count(*) filter (where o.oy = 'kabul') kabul, count(*) filter (where o.oy = 'ret') ret from oyun.kanun_oylari o where o.asama = 'ilk' group by o.kanun_id) x on x.kanun_id = k.id
   where k.durum = 'yururlukte' and x.kabul >= 20 order by x.ret::numeric / (x.kabul + x.ret), x.kabul desc limit 1;
  if found then rek := rek || jsonb_build_object('sira', 10, 'grup', 'meclis', 'baslik', 'En geniş uzlaşı', 'alt', 'Meclis''in en büyük çoğunlukla kabul ettiği kanun',
      'deger', '%' || round(r.kabul * 100.0 / (r.kabul + r.ret))::int || ' kabul', 'ne', r.baslik || ' (' || r.kabul || ' kabul, ' || r.ret || ' ret)'); end if;

  select g.user_id, count(distinct g.yeni_parti) c into r from oyun.parti_gecis g join oyun.profiller p on p.id = g.user_id and not p.yasakli and not p.yonetici
   where g.yeni_parti is not null group by g.user_id order by 2 desc, min(g.zaman) limit 1;
  if found and r.c >= 3 then rek := rek || jsonb_build_object('sira', 11, 'grup', 'meclis', 'baslik', 'Siyasetin gezgini', 'alt', 'En çok farklı partinin rozetini takan', 'deger', r.c || ' farklı parti', 'kisi', oyun.muze_kisi(r.user_id)); end if;

  -- MEYDAN
  select m.user_id, m.baslik, i.ad il, x.c into r from (select k.miting_id, count(*) c from oyun.miting_katilim k group by k.miting_id order by 2 desc limit 1) x
    join oyun.mitingler m on m.id = x.miting_id left join oyun.iller i on i.id = m.il_id;
  if found then rek := rek || jsonb_build_object('sira', 12, 'grup', 'meydan', 'baslik', 'Meydanları dolduran', 'alt', 'En kalabalık miting' || coalesce(' · ' || r.il, ''), 'deger', r.c || ' katılımcı', 'kisi', oyun.muze_kisi(r.user_id)); end if;

  select m.user_id, count(*) c into r from oyun.mesajlar m join oyun.profiller p on p.id = m.user_id and not p.yasakli and not p.yonetici
   where not m.gorevli and m.kanal not like 'yonetim%' group by m.user_id order by 2 desc limit 1;
  if found then rek := rek || jsonb_build_object('sira', 13, 'grup', 'meydan', 'baslik', 'Kahvehanenin sesi', 'alt', 'Sohbetlerde en çok konuşan', 'deger', oyun.tl(r.c) || ' mesaj', 'kisi', oyun.muze_kisi(r.user_id)); end if;

  select m.user_id, x.c into r from (select t.mesaj_id, count(*) c from oyun.mesaj_tepki t where t.tur = 'kanal' group by t.mesaj_id order by 2 desc limit 50) x
    join oyun.mesajlar m on m.id = x.mesaj_id join oyun.profiller p on p.id = m.user_id and not p.yasakli and not p.yonetici where not m.gorevli order by x.c desc limit 1;
  if found then rek := rek || jsonb_build_object('sira', 14, 'grup', 'meydan', 'baslik', 'Ülkeyi kıpırdatan mesaj', 'alt', 'Tek bir mesajla en çok tepki alan', 'deger', r.c || ' tepki', 'kisi', oyun.muze_kisi(r.user_id)); end if;

  select u.user_id, u.c into r from (
      select a.user_id, count(*) c from (select g.user_id, g.gun, g.gun - (row_number() over (partition by g.user_id order by g.gun))::int grp from oyun.oyuncu_aktif_gun g) a
       group by a.user_id, a.grp) u join oyun.profiller p on p.id = u.user_id and not p.yasakli order by u.c desc limit 1;
  if found then rek := rek || jsonb_build_object('sira', 15, 'grup', 'meydan', 'baslik', 'Hiç ara vermeyen', 'alt', 'En uzun kesintisiz giriş serisi', 'deger', r.c || ' gün üst üste', 'kisi', oyun.muze_kisi(r.user_id)); end if;

  -- DEVLET
  select m.user_id, extract(epoch from (min(m.bas) - p.olusturma)) sn into r from oyun.makamlar m join oyun.profiller p on p.id = m.user_id and not p.yasakli
   where m.tur in ('mv', 'bakan', 'cb', 'tbmm', 'cb_yardimcisi') group by m.user_id, p.olusturma having min(m.bas) > p.olusturma order by 2 limit 1;
  if found then rek := rek || jsonb_build_object('sira', 16, 'grup', 'devlet', 'baslik', 'Işık hızında yükseliş', 'alt', 'Vatandaşlıktan makama en hızlı ulaşan',
      'deger', case when r.sn < 3600 then greatest(1, floor(r.sn / 60))::int || ' dakika' when r.sn < 172800 then floor(r.sn / 3600)::int || ' saat' else floor(r.sn / 86400)::int || ' gün' end,
      'kisi', oyun.muze_kisi(r.user_id)); end if;

  -- EKONOMİ VE KÜLTÜR
  select k.yazar, k.baslik, k.satilan into r from oyun.uc_kitap k join oyun.profiller p on p.id = k.yazar and not p.yasakli where coalesce(k.satilan, 0) > 0 order by k.satilan desc limit 1;
  if found then rek := rek || jsonb_build_object('sira', 17, 'grup', 'kultur', 'baslik', 'Çok satanlar listesinin zirvesi', 'alt', '«' || r.baslik || '»', 'deger', oyun.tl(r.satilan) || ' adet', 'kisi', oyun.muze_kisi(r.yazar)); end if;

  select t.sunucu, t.baslik, t.zirve into r from oyun.tv_program t join oyun.profiller p on p.id = t.sunucu and not p.yasakli where coalesce(t.zirve, 0) > 0 order by t.zirve desc, t.id limit 1;
  if found then rek := rek || jsonb_build_object('sira', 18, 'grup', 'kultur', 'baslik', 'Reyting rekoru', 'alt', '«' || r.baslik || '»', 'deger', r.zirve || ' anlık izleyici', 'kisi', oyun.muze_kisi(r.sunucu)); end if;

  select y.kim, y.tutar into r from oyun.muzayede_peyler y join oyun.profiller p on p.id = y.kim and not p.yasakli order by y.tutar desc, y.zaman limit 1;
  if found then rek := rek || jsonb_build_object('sira', 19, 'grup', 'kultur', 'baslik', 'Müzayedenin son sözü', 'alt', 'Tek pey ile verilen en yüksek teklif', 'deger', oyun.tl(r.tutar) || ' ₺', 'kisi', oyun.muze_kisi(r.kim)); end if;

  -- ============================ MERAK KABİNESİ ============================
  select count(*), count(*) filter (where extract(hour from zaman at time zone tz) < 6) into n, n2 from oyun.mesajlar where kanal not like 'yonetim%';
  if n > 0 then
    mer := mer || jsonb_build_object('ikon', 'mesaj', 'sayi', oyun.tl(n), 'baslik', 'kez söz alındı', 'metin', 'Sohbet meydanlarında bugüne dek yazılan mesaj sayısı. Ülke hiç susmadı.');
    mer := mer || jsonb_build_object('ikon', 'ay', 'sayi', '%' || replace(round(n2 * 100.0 / n, 1)::text, '.', ','), 'baslik', 'gece yarısından sonra', 'metin', 'Mesajların bu kadarı 00.00 ile 06.00 arasında yazıldı. Siyaset bu ülkede uyumuyor.');
  end if;

  select extract(hour from zaman at time zone tz)::int s, count(*) c into r from oyun.mesajlar where zaman > now() - interval '30 days' group by 1 order by 2 desc limit 1;
  if found then mer := mer || jsonb_build_object('ikon', 'saat', 'sayi', lpad(r.s::text, 2, '0') || '.00', 'baslik', 'ülkenin en hareketli saati', 'metin', 'Son 30 günde meydanların en kalabalık olduğu saat. Kulisler en çok bu saatte ısınıyor.'); end if;

  select (zaman at time zone tz)::date g, count(*) c into r from oyun.mesajlar group by 1 order by 2 desc limit 1;
  if found then mer := mer || jsonb_build_object('ikon', 'takvim', 'sayi', to_char(r.g, 'DD.MM.YYYY'), 'baslik', 'tarihin en gürültülü günü', 'metin', 'O gün tek başına ' || oyun.tl(r.c) || ' mesaj yazıldı.'); end if;

  select t.emoji, count(*) c, (select count(*) from oyun.mesaj_tepki) top into r from oyun.mesaj_tepki t group by 1 order by 2 desc limit 1;
  if found then mer := mer || jsonb_build_object('ikon', 'kalp', 'sayi', r.emoji, 'baslik', 'ülkenin en sevdiği tepki', 'metin', oyun.tl(r.top) || ' tepkinin ' || oyun.tl(r.c) || ' tanesi bu.' || case when r.emoji like '❤%' then ' Kavgası bol bu ülkede en çok sevgi gönderildi.' else '' end); end if;

  select count(*) into n from oyun.kanun_oylari;
  select count(*) filter (where oy = 'kabul') into n2 from oyun.kanun_oylari;
  if n > 0 then mer := mer || jsonb_build_object('ikon', 'oy', 'sayi', oyun.tl(n), 'baslik', 'Meclis''te kullanılan oy', 'metin', 'Vekillerin elektronik oylamada bastığı düğme sayısı; kabul oranı %' || round(n2 * 100.0 / n)::int || '.'); end if;

  select count(*) into n from oyun.kanunlar;
  select count(*) filter (where durum = 'geri_cekildi') into n2 from oyun.kanunlar;
  if n > 0 and n2 > 0 then mer := mer || jsonb_build_object('ikon', 'cop', 'sayi', oyun.tl(n2), 'baslik', 'kanun teklifi geri çekildi', 'metin', 'Meclis''e sunulan her ' || greatest(1, round(n::numeric / n2))::int || ' tekliften biri sahibi tarafından sessizce geri alındı. Yalnızca '
      || (select count(*) from oyun.kanunlar where durum = 'yururlukte') || ' tanesi yürürlüğe girebildi.'); end if;

  select coalesce(sum(c - 1), 0), count(*) filter (where c > 1) into n, n2 from (select user_id, count(*) c from oyun.parti_gecis where yeni_parti is not null group by user_id) x;
  if n > 0 then mer := mer || jsonb_build_object('ikon', 'gecis', 'sayi', oyun.tl(n), 'baslik', 'kez rozet değişti', 'metin', 'Bir partiyi bırakıp başka bir partiye katılanların toplam geçiş sayısı. Vatandaşların %' || round(n2 * 100.0 / greatest(oyuncu, 1))::int || ' kadarı en az bir kez saf değiştirdi.'); end if;

  select count(*) into n from oyun.oylar;
  if n > 0 then mer := mer || jsonb_build_object('ikon', 'sandik', 'sayi', oyun.tl(n), 'baslik', 'oy pusulası sandıkta', 'metin', 'Genel, cumhurbaşkanlığı ve yerel seçimlerde atılan oy. Her biri gizli; hiçbirinin sahibi bilinmez.'); end if;

  select i.ad, count(*) c into r from oyun.profiller p join oyun.iller i on i.id = p.il_id where not p.yasakli group by i.ad order by 2 desc limit 1;
  if found then mer := mer || jsonb_build_object('ikon', 'harita', 'sayi', r.ad, 'baslik', 'ülkenin en kalabalık ili', 'metin', oyun.tl(r.c) || ' vatandaş burada yaşıyor; her ' || greatest(1, round(oyuncu::numeric / r.c))::int || ' kişiden biri.'); end if;

  select (olusturma at time zone tz)::date g, count(*) c into r from oyun.profiller group by 1 order by 2 desc limit 1;
  if found then mer := mer || jsonb_build_object('ikon', 'kapi', 'sayi', oyun.tl(r.c), 'baslik', 'kişi bir günde vatandaş oldu', 'metin', to_char(r.g, 'DD.MM.YYYY') || ' tarihinde ülke kapılarında kuyruk vardı.'); end if;

  select coalesce(sum(adet), 0) into n from oyun.uc_kitap_satis;
  if n > 0 then mer := mer || jsonb_build_object('ikon', 'kitap', 'sayi', oyun.tl(n), 'baslik', 'kitap satıldı', 'metin', 'Ülkenin yazarlarının kitaplarından satılan toplam adet. Bu ülke okuyor.'); end if;

  return jsonb_build_object('ilkler_ek', ilk, 'rekorlar_ek', rek, 'merak', mer);
end $$;

-- Müzenin tam verisi: salonlar + genişletilmiş ilkler/rekorlar + merak kabinesi
create or replace function oyun.muze_tam() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v jsonb := oyun.muze_hesapla() || oyun.muze_salonlar(); m jsonb := oyun.muze_merak();
begin
  return v || jsonb_build_object('ilkler', coalesce(v->'ilkler', '[]'::jsonb) || coalesce(m->'ilkler_ek', '[]'::jsonb),
                                 'rekorlar', coalesce(v->'rekorlar', '[]'::jsonb) || coalesce(m->'rekorlar_ek', '[]'::jsonb),
                                 'merak', coalesce(m->'merak', '[]'::jsonb));
end $$;

-- Hesap ağır (~6 sn): oyuncu beklemesin diye önbelleği 10 dakikada bir zamanlanmış görev yeniler.
create or replace function oyun.muze_onbellek_yenile() returns void
language plpgsql security definer set search_path = '' as $$
begin
  if not pg_try_advisory_xact_lock(hashtext('muze_onbellek')) then return; end if;
  insert into oyun.muze_onbellek (id, veri, zaman) values (1, oyun.muze_tam(), now())
    on conflict (id) do update set veri = excluded.veri, zaman = excluded.zaman;
end $$;
revoke all on function oyun.muze_onbellek_yenile() from public, anon, authenticated;

do $$ begin
  perform cron.unschedule(jobid) from cron.job where jobname = 'muze-onbellek';
  perform cron.schedule('muze-onbellek', '*/10 * * * *', 'select oyun.muze_onbellek_yenile()');
end $$;

create or replace function public.siyaset_muzesi()
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v jsonb; z timestamptz; u uuid := auth.uid(); v_gun date := (now() at time zone 'Europe/Istanbul')::date; yeni int := 0;
begin
  select veri, zaman into v, z from oyun.muze_onbellek where id = 1;
  -- Önbelleği zamanlanmış görev tazeler; burada yalnız hiç yoksa / eski biçimdeyse ya da görev durmuşsa (1 saat) hesaplanır.
  if v is null or not (v ? 'merak') or z < now() - interval '1 hour' then
    if pg_try_advisory_xact_lock(hashtext('muze_onbellek')) then
      v := oyun.muze_tam();
      insert into oyun.muze_onbellek (id, veri, zaman) values (1, v, now())
        on conflict (id) do update set veri = excluded.veri, zaman = excluded.zaman;
    elsif v is null then
      v := oyun.muze_tam();
    end if;
  end if;
  if u is not null then
    insert into oyun.muze_ziyaret (gun, user_id) values (v_gun, u) on conflict do nothing;
    get diagnostics yeni = row_count;
    if yeni > 0 then update oyun.muze_sayac set toplam = toplam + 1 where id = 1; end if;
  end if;
  return v || jsonb_build_object('ziyaret', jsonb_build_object(
    'bugun', (select count(*) from oyun.muze_ziyaret where muze_ziyaret.gun = v_gun),
    'toplam', (select toplam from oyun.muze_sayac where id = 1)));
end $$;
