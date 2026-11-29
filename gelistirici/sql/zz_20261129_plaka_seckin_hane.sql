-- 29.11.2026 — Özel plaka: "01 TC 006" seçkin sayılıyordu (Talep kutusu, oyuncu Ulaş)
-- Hata: plaka_kaydet numarayı tamsayıya çevirip (006 → 6) "n <= 99 ise seçkin" diyordu; ayrıca standart plakada
--   baştaki sıfırı (006, 0123) yasaklıyordu. Hata mesajındaki "01–99" ifadesi oyuncuya il kodu (01 Adana) gibi görünüyordu.
-- Kural (kalıcı): Seçkinliği numaranın yazılışı belirler, değeri değil.
--   · Seçkin Plaka: tek harfli plaka (06 K 1234 dahil) ya da 1–2 haneli numara (06 AB 7, 35 ABC 07).
--   · Standart Plaka: 2–3 harf + 3–4 haneli numara; baştaki sıfır serbest (01 TC 006, 34 AB 0123, 35 AY 1923).
--   · İl kodu (01–81) seçkinliği hiç etkilemez.
-- Aynı plaka iki kişide olmaz kuralı değişmedi (m2_plaka_tekil dizini il+harf+numara değeriyle çalışır).
-- Oyuncu verisi değişmez; yalnız fonksiyon ve mağaza açıklama metni güncellenir.

create or replace function public.plaka_kaydet(p_il integer, p_harf text, p_rakam text) returns jsonb
language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); h text; rk text; n integer; seckin boolean; mv oyun.m2_plaka; metin text; ucretli boolean := false;
begin
  if not oyun.hak_var(p.id, 'plaka') and not oyun.hak_var(p.id, 'plaka_seckin') then raise exception 'Özel Plaka''n yok. Mağaza''dan alabilirsin.'; end if;
  h := upper(btrim(coalesce(p_harf, ''))); rk := btrim(coalesce(p_rakam, ''));
  if p_il is null or p_il not between 1 and 81 then raise exception 'İl kodu 01 ile 81 arasında olmalı.'; end if;
  if h !~ '^[ABCDEFGHIJKLMNOPRSTUVYZ]{1,3}$' then raise exception 'Plakada 1–3 harf olur; Ç, Ğ, İ, Ö, Ş, Ü, Q, W ve X kullanılmaz.'; end if;
  if rk !~ '^[0-9]{1,4}$' then raise exception 'Plaka numarası 1–4 rakam olmalı.'; end if;
  n := rk::integer;
  if n < 1 then raise exception 'Plaka numarası 0 olamaz.'; end if;
  -- seçkinlik: tek harf ya da 1–2 haneli numara (yazılış; değer değil, il kodu değil)
  seckin := length(h) = 1 or length(rk) <= 2;
  if seckin and not oyun.hak_var(p.id, 'plaka_seckin') then
    raise exception 'Tek harfli (ör. 06 K 1234) ya da 1–2 haneli numaralı (ör. 35 AB 07) plakalar Seçkin Plaka ister. İl kodu fark etmez: 2–3 harf ve 3–4 haneli numara (ör. 01 TC 006, 35 AY 1923) Özel Plaka ile alınır.';
  end if;
  if oyun.m2_plaka_yasak(h) or oyun.kufurlu(h) or oyun.bolucu(h) then raise exception 'Bu harf grubu plakada kullanılamaz.'; end if;
  metin := lpad(p_il::text, 2, '0') || ' ' || h || ' ' || rk;
  perform pg_advisory_xact_lock(hashtext('m2_plaka'));
  if exists (select 1 from oyun.m2_plaka where il = p_il and harf = h and rakam::integer = n and user_id <> p.id) then
    raise exception 'Bu plaka başka bir oyuncuda. Başka bir harf ya da numara dene.';
  end if;
  select * into mv from oyun.m2_plaka where user_id = p.id for update;
  if mv.user_id is not null and mv.il = p_il and mv.harf = h and mv.rakam = rk then return jsonb_build_object('plaka', metin); end if;
  if mv.user_id is not null and mv.secildi then
    if not oyun.m2_jeton_harca(p.id, 'plaka_degis') then raise exception 'Plakanı yeniden değiştirmek için Plaka Değiştirme hakkı gerekir.'; end if;
    ucretli := true;
  end if;
  insert into oyun.m2_plaka(user_id, il, harf, rakam, metin, secildi, zaman) values (p.id, p_il, h, rk, metin, true, t)
  on conflict (user_id) do update set il = excluded.il, harf = excluded.harf, rakam = excluded.rakam, metin = excluded.metin, secildi = true, zaman = excluded.zaman;
  return jsonb_build_object('plaka', metin, 'ucretli', ucretli, 'seckin', seckin);
end $$;

-- Mağaza açıklamaları (yalnız metin; fiyat/aktiflik değişmez)
update oyun.paketler set aciklama = 'Profilinde, oyuncu kartında ve sohbette kişisel plakan: 2–3 harf ve 3–4 haneli numara (ör. 01 TC 006, 35 AY 1923). Her plaka yalnız bir kişide olur; makamdayken plaka altın makam görünümüne geçer. İlk plakanı seçmek ücretsizdir.'
 where urun_id = 'secimonline.vanity_plate';
update oyun.paketler set aciklama = 'Tek harfli ya da 1–2 haneli numaralı kıt plakalar (ör. 06 K 07, 35 AB 7). İl kodu fark etmez. Özel Plaka''nın bütün özellikleri dahildir.'
 where urun_id = 'secimonline.vanity_plate_elite';
