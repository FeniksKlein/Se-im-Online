-- 2026-11-29: 1 haftalık hesap avukat olabilsin (canlıya uygulandı)
-- * Hukuk Akademisine ilk günden katılım serbest (önce 7 gün şartı vardı)
-- * Sınav açılışı = greatest(hesap oluşturma + 7 gün, akademiye katılış) — ayrı 24 saat bekleme yok
-- * Staj vakalarında doğru cevaptan sonra bekleme yok; 15 dk bekleme yalnız yanlış cevaptan sonra
-- Örnek: 22 Kasım 20:00'de başlayan oyuncu 29 Kasım 20:00'de sınava girip aynı akşam ruhsat alabilir
create or replace function oyun.avukat_sinav_acilis(p_olusturma timestamptz, p_baslangic timestamptz)
returns timestamptz language sql immutable set search_path to '' as
$$ select greatest(p_olusturma + interval '7 days', p_baslangic) $$;
-- public.avukat_akademiye_katil, avukat_sinav_gonder, avukat_durum, avukat_pratik_gonder
-- bu fonksiyonu kullanacak şekilde güncellendi (Supabase migration: avukatlik_7_gunde_ruhsat).
