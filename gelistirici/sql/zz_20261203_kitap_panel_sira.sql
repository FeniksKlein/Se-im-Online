-- 03.12.2026 · KİTAP PANELİ: YAYINEVİ YÖNETİCİSİNİN KİTAPLARI LİSTENİN BAŞINDA (sürüm 2026.12.03-9)
-- Şikâyet (Destek #1026, #998, #1003, #976; Ercan "yayına al hemen"): "Yayınevi yönetim paneli hâlâ çok karışık, bütün kitaplar
-- tek listede, kendi yayınevimizin kitaplarını bulamıyoruz, stok güncellemesi çok zor."
-- Mağazadaki uygulama (2026.12.02-10 ve öncesi) İş Dünyası › Kitap ve yayınevi listesini SUNUCUNUN verdiği sırayla çizer
-- (eskiden en yeni kitap önce; 491 kitap). Bu yama yalnız sırayı değiştirir, mağaza güncellemesi gerekmez:
--   0  yöneticisi olduğun yayınevine gelen, karar bekleyen dosyalar
--   1  yayınevinin stoğu BİTEN kitapları
--   2  yayınevinin stoğu AZALAN (≤10) kitapları
--   3  yayınevinin diğer kitapları (stoğu azdan çoğa)
--   4  yazarı olduğun kitaplar
--   5  diğer bütün kitaplar (en yeni önce, eskisi gibi)
-- Veri, alanlar ve yetkiler aynı; yeni ekran (Kitaplar › Yayınevim) kendi sırasını zaten kendisi kurar.
-- Tekrar çalıştırmak güvenlidir (oyun._yama, işaret: YAYINEVIM_SIRA).

select oyun._yama('public.uc_kitap_panel()',
  $a$) order by k.id desc) from oyun.uc_kitap k join oyun.sirketler s on s.id=k.yayinevi$a$,
  $b$) order by /*YAYINEVIM_SIRA*/
    case when k.durum in ('teklif','yayinda') and k.yayinevi = any(array(select so9.sirket_id from oyun.sirket_ortaklari so9 where so9.user_id=u and so9.pay>=50)) then
      case when k.durum='teklif' then 0 when k.stok<=0 then 1 when k.stok<=10 then 2 else 3 end
    when k.yazar=u then 4 else 5 end,
    case when k.durum='yayinda' and k.yayinevi = any(array(select so9.sirket_id from oyun.sirket_ortaklari so9 where so9.user_id=u and so9.pay>=50)) then k.stok end asc nulls last,
    k.id desc) from oyun.uc_kitap k join oyun.sirketler s on s.id=k.yayinevi$b$,
  $c$YAYINEVIM_SIRA$c$, true);
