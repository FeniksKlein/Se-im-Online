-- 03.12.2026 · DETP (parti 25) genel başkanlık kurultayı — Ercan: "5 Aralık (Cumartesi) kurultay ayarla; saat 15:00'ten sonra üye olanlar oy kullanamasın".
-- CANLIDA UYGULANDI (03.12 ~13.40). Seçim #134171. Üyelik kesimi = basvuru_bas (oyun.onsecim_uyelik_kesim: olağan/ara kurultayda başvuru açılışı).
insert into oyun.secimler(tur, donem, basvuru_bas, basvuru_bit, oy_bas, oy_bit, sonuc_at, goreve_bas, ara, hedef_parti_id, ara_neden, durum)
values ('kurultay', 'ara-gb-25-20261205-yonetim',
  timestamptz '2026-12-03 15:00:00+03', timestamptz '2026-12-05 08:00:00+03',
  timestamptz '2026-12-05 08:00:00+03', timestamptz '2026-12-05 22:00:00+03',
  timestamptz '2026-12-05 22:30:00+03', timestamptz '2026-12-05 23:00:00+03',
  true, 25, 'yonetim_karari', 'bekliyor');
insert into oyun.secim_takvim_istisna(donem, neden, onaylayan)
values ('ara-gb-25-20261205-yonetim', 'DETP genel başkanlık kurultayı 5 Aralık Cumartesi; üyelik kesimi 3 Aralık 15:00 (başvuru açılışı)', 'Oyun sahibi (2026-12-03 kararı)')
on conflict (donem) do nothing;
-- Duyuru: oyun.olay('parti', …, null, 25) + 66 DETP üyesine bildirim.
