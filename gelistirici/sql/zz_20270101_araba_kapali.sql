-- 01.01.2027 · ARABALAR ŞİMDİLİK KAPALI (Ercan: "Biz bu sistemi oturtana kadar gerçek araba sistemini şimdilik bi kaldır (alan yoksa tabi)")
-- Kapatma anında satılmış araba yoktu. Plakalar açık kalır (gerçek parayla alındı); sohbette ve profilde eskisi gibi görünür.
-- Yeniden açmak: update oyun.uzaktan_modul_ayar set acik = true where kod = 'araba';  + zz_20270101_araba_plaka.sql içindeki iki ürün açıklaması ve üç Boğaz 62 katalog satırı.
-- araba_plaka ve plaka_ek_urun'dan SONRA çalışır; iki kez çalıştırmak güvenlidir.
set local lock_timeout = '4s';
lock table oyun.crs_arac in share row exclusive mode;
do $g$ begin if exists (select 1 from oyun.crs_arac) and not exists (select 1 from oyun.uzaktan_modul_ayar where kod = 'araba') then raise exception 'Araba alan oyuncu var, kapatılmadı.'; end if; end $g$;
insert into oyun.uzaktan_modul_ayar(kod, ad, acik, aciklama) values ('araba', 'Arabalar', false, 'Araba satışı, garaj ve makama arabayla geliş. Kapatılınca hiçbiri görünmez; plakalar sohbette kalır, kayıtlar silinmez.') on conflict (kod) do nothing;
select oyun_yonetim.yama('public.carsi_arac_yeni(text,integer,numeric,bigint)', $a$  select * into a from oyun.plk_ayar where id; select * into m$a$, $b$  if not oyun.uzaktan_modul_acik('araba') then raise exception 'Araba satışı şu an kapalı.'; end if; /*ARABA_KAPI*/
  select * into a from oyun.plk_ayar where id; select * into m$b$);
do $y$ begin if pg_get_functiondef('public.carsi_arac_al(bigint,integer,numeric)'::regprocedure) like '%p_tip is null or p_tip not between 0 and 2%' then
perform oyun_yonetim.yama('public.carsi_arac_al(bigint,integer,numeric)', $a$  if p_tip is null or p_tip not between 0 and 2$a$, $b$  if not oyun.uzaktan_modul_acik('araba') then raise exception 'Araba satışı şu an kapalı.'; end if; /*ARABA_KAPI*/
  if p_tip is null or p_tip not between 0 and 2$b$);
end if; end $y$;
select oyun_yonetim.yama('oyun.plk_binek(uuid)', $a$  select case when coalesce(b.cb, false)$a$, $b$  select case when not oyun.uzaktan_modul_acik('araba') then null when coalesce(b.cb, false)$b$);
delete from oyun.muzayede_katalog k where k.kod in ('o_b62_kiraz', 'o_b62_krem', 'o_b62_cam') and not oyun.uzaktan_modul_acik('araba') and not exists (select 1 from oyun.muzayede_eserler e where e.katalog = k.kod);
update oyun.paketler set aciklama = 'Profilinde, oyuncu kartında ve sohbette kişisel plakan: 2–3 harf ve 3–4 haneli numara (ör. 01 TC 006, 35 AY 1923). Her plaka yalnız bir kişide olur; makamdayken kırmızı makam plakasına döner. İlk plakanı seçmek ücretsizdir.' where urun_id = 'secimonline.vanity_plate' and not oyun.uzaktan_modul_acik('araba');
update oyun.paketler set aciklama = 'Altın harfli, tek harfli ya da 1–2 haneli numaralı kıt plakalar (ör. 06 K 07, 35 AB 7). İl kodu fark etmez. Özel Plaka''nın bütün özellikleri dahildir.' where urun_id = 'secimonline.vanity_plate_elite' and not oyun.uzaktan_modul_acik('araba');
