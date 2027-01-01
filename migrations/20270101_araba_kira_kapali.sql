-- 01.01.2027 · GALERİDEN KİRALAMA KAPALI (Ercan: "Kiralamayı galeriler değil kiralama şirketleri yapacak, kiralama varsa yayında kaldır sadece 0 araç satışı olsun")
-- Kapatma anında kiralık araba yoktu. Kira kodu (plk_galeri_al p_gun, plk_bayi_tick, crs_arac.kira_bitis) ileride kiralama şirketleri için duruyor. oto_bayi'den SONRA; iki kez çalıştırmak güvenlidir.
set local lock_timeout = '4s';
insert into oyun.uzaktan_modul_ayar(kod, ad, acik, aciklama) values ('araba_kira', 'Galeriden araba kiralama', false, 'Kapalı: galeriler yalnız sıfır araba satar. Kiralamayı ileride kiralama şirketleri yapacak.') on conflict (kod) do nothing;
create or replace function oyun.plk_kira_acik(p_sirket bigint, p_model text) returns boolean language sql stable set search_path = '' as $f$ select oyun.uzaktan_modul_acik('araba_kira') and coalesce((select b.kira_acik from oyun.plk_bayi b where b.sirket_id = p_sirket and b.model = p_model), true) $f$;
select oyun_yonetim.yama('public.carsi_bayi(bigint)', $a$'kasa', floor(s.kasa), 'satis_alt'$a$, $b$'kasa', floor(s.kasa), 'kiralama', oyun.uzaktan_modul_acik('araba_kira'), 'satis_alt'$b$);
do $g$ begin if to_regclass('oyun.pazar_sektor') is not null then update oyun.pazar_sektor set aciklama = 'Sıfır arabaları sabit fiyattan alır, kendi fiyatıyla gerçek oyunculara satar.' where kod = 'oto_galeri'; end if; end $g$;
revoke all on function oyun.plk_kira_acik(bigint, text) from public, anon, authenticated;
