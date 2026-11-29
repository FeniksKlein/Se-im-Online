-- 29.11.2026 — Çoklu hesap incelemesi: kendi silinmiş eski hesap yeni hesabı engellemesin (Talep #465, oktayustaoglu)
-- Hata: oyuncu aynı telefonda bir hesap açıp kendisi silmiş, yarım saat sonra yeni hesap açmış. oyun.suphe silinmiş
--   hesabı da "bu cihazda daha önce açılmış başka hesap" sayıyor; yeni hesap günlerce oy kullanamıyor, aday olamıyor.
-- Kural (kalıcı): Aynı cihazdaki eski hesap şu iki şart birlikte sağlanırsa engel sayılmaz:
--   1) hesap sahibi tarafından silinmiş (oyun.cihaz_kendi_silme), ve
--   2) silinen hesabın cihazdaki son oturumu yeni hesap açılmadan ÖNCE bitmiş (iki hesap hiç aynı anda kullanılmamış).
--   Yedek hesap açıp eskisini sonradan silenler (iki hesap aynı dönemde kullanılmış) yine yönetici incelemesine düşer.
--   Sil-yeniden aç ile aynı seçimde ikinci oy: uyari() zaten hesabın seçim başlangıcından en az min_hesap_gun önce
--   açılmış olmasını istiyor; yeni hesap, eski hesabın oy verdiği seçimde oy kullanamaz.
-- Oyuncu verisi değişmez; yalnız fonksiyon güncellenir.

create or replace function oyun.suphe(u uuid) returns text
language sql stable set search_path to 'oyun', 'public', 'extensions', 'pg_temp' as $$
  select case when not (select coklu_kontrol from oyun.ayarlar where id = 1) then null
              when exists (select 1 from oyun.hesap_onay where user_id = u) then null
              when exists (select 1 from oyun.bagli_hesaplar(u) b join oyun.profiller x on x.id = b
                           where x.olusturma < (select olusturma from oyun.profiller where id = u)
                             and not (oyun.cihaz_kendi_silme(x.engel_neden, x.kad)
                                      and coalesce((select max(o.son) from oyun.oturumlar o where o.user_id = x.id), x.olusturma)
                                          < (select olusturma from oyun.profiller where id = u)))
                then 'Bu cihazda daha önce açılmış başka bir hesap var. Bir insan yalnızca bir vatandaş olabilir; hesabın yönetici incelemesinden geçene kadar oy kullanamaz, aday olamaz ve parti kuramaz. Aynı cihazı aile içinde paylaşıyorsanız yöneticiye bildirin.' end
$$;
