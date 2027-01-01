-- =====================================================================
--  159 · RPC YÜZEYİ: varsayılan kapalı, istemci izin listesi, sabit search_path
--
--  Neden 14_guvenlik.sql değil: 06_yetkiler ve sonraki modüller fonksiyon
--  fonksiyon grant eder. Bu dosya kurulum işleminin EN SONUNDA çalışır
--  (sql_birlestir.js, kalicilik_son.sql ve guncelleme_bitti'den sonra) ki
--  önceki grant'lar geri alınsın.
--
--  Karar:
--    • İnternete açık şema public'tir (01_sema: oyun şeması açılmaz).
--    • public ve oyun'daki bütün fonksiyonlardan PUBLIC / anon / authenticated
--      EXECUTE alınır.
--    • authenticated yalnızca istemcinin çağırdığı adlara (aşağıdaki dizi)
--      yeniden açılır. Ad canlıda yoksa atlanır.
--    • anon yalnızca giriş ekranından önce okunan surum ve uygulama_ayar (+ ön-istek kancası kalkan2_kapi).
--    • service_role (edge function, ödeme, push, kur kaydı) public ve oyun'daki
--      fonksiyonları çalıştırabilir. Bu anahtar uygulamada yoktur.
--    • Paralel PR #38: oyun.canli_sinyal_gorur(text) RLS koşuludur, authenticated
--      açık kalır. oyun.canli_sinyal(text) ve tetikleyici istemciye kapalıdır.
--      PR #40: public.reklam_hazirla() authenticated listesindedir;
--      public.reklam_ssv_isle(jsonb) yalnız service_role. Bu dalda fonksiyon
--      yoksa grant atlanır.
--    • admin_* ayrı şemaya taşınmadı: yönetici paneli aynı uygulamadan, oyuncunun
--      oturumuyla çağırır. Her admin_* gövdesi oyun.yetki_zorunlu veya
--      oyun.yonetici_zorunlu ile açılır (test bunu kaynakta doğrular).
--      İstemcinin çağırmadığı admin_* adları authenticated'a hiç verilmez.
--    • Tetikleyici, cron (postgres) ve security definer iç çağrıları sahip
--      olarak çalışır; EXECUTE listesine bağlı değildir.
--    • search_path'i boş olan fonksiyonlara sabit yol yazılır:
--      oyun, public, extensions, pg_temp. Zaten ayarlı olanlara dokunulmaz
--      (örneğin search_path = '' ile tam nitelikli yazılmış fonksiyonlar).
--    • Bundan sonra postgres/supabase_admin'in oluşturduğu fonksiyonlar
--      anon ve authenticated'a kendiliğinden açılmaz. Yeni bir RPC için
--      hem bu diziyi güncellemek hem authenticated'a grant gerekir.
--
--  Canlı veritabanına bu dosya tek başına da uygulanabilir (migrations kopyası).
--  Oyuncu verisini değiştirmez. Tekrar çalıştırmak güvenlidir.
-- =====================================================================

-- Gelecekteki fonksiyonlar: PUBLIC varsayılanı ve Supabase'in anon/authenticated
-- varsayılanı kalkar; service_role (sunucu) açık kalır.
-- Şema düzeyindeki REVOKE, Postgres'in fonksiyonlara gömülü PUBLIC hakkını silmez
-- (şema ACL'i bu varsayılanın ÜSTÜNE eklenir). Kaldırma genel (şemasız) olmalıdır.
do $varsayilan$
declare r text;
begin
  foreach r in array array['postgres', 'supabase_admin'] loop
    if exists (select 1 from pg_roles where rolname = r) then
      execute format('alter default privileges for role %I revoke execute on functions from PUBLIC, anon, authenticated', r);
      execute format('alter default privileges for role %I in schema public revoke execute on functions from PUBLIC, anon, authenticated', r);
      execute format('alter default privileges for role %I in schema oyun revoke execute on functions from PUBLIC, anon, authenticated', r);
      if exists (select 1 from pg_roles where rolname = 'service_role') then
        execute format('alter default privileges for role %I in schema public grant execute on functions to service_role', r);
        execute format('alter default privileges for role %I in schema oyun grant execute on functions to service_role', r);
      end if;
    end if;
  end loop;
end
$varsayilan$;

-- Yeni fonksiyon unutulursa search_path'i yine sabitlensin. Kurulumda
-- oluşturulamazsa (yetki) mevcut fonksiyonlar aşağıdaki döngüyle düzelir.
create or replace function oyun.fn_search_path_sabitle()
returns event_trigger
language plpgsql
security definer
set search_path = pg_catalog
as $sabit$
declare
  cmd record;
  cfg text[];
begin
  for cmd in
    select *
    from pg_event_trigger_ddl_commands()
    where command_tag = 'CREATE FUNCTION'
      and schema_name in ('public', 'oyun')
      and not coalesce(in_extension, false)
  loop
    select p.proconfig into cfg
    from pg_proc p
    where p.oid = cmd.objid;
    if cfg is null or not exists (select 1 from unnest(cfg) c where c like 'search_path=%') then
      begin
        execute format('alter function %s set search_path = oyun, public, extensions, pg_temp', cmd.objid::regprocedure);
      exception when others then
        raise warning 'search_path ayarlanamadı (%): %', cmd.object_identity, sqlerrm;
      end;
    end if;
  end loop;
end
$sabit$;

revoke all on function oyun.fn_search_path_sabitle() from public, anon, authenticated;

do $tetik$
begin
  if exists (select 1 from pg_event_trigger where evtname = 'oyun_fn_search_path') then
    drop event trigger oyun_fn_search_path;
  end if;
  create event trigger oyun_fn_search_path
    on ddl_command_end
    when tag in ('CREATE FUNCTION')
    execute function oyun.fn_search_path_sabitle();
exception when insufficient_privilege or feature_not_supported then
  raise notice 'search_path olay tetikleyicisi kurulamadı; mevcut fonksiyonlar yine de ayarlanır.';
end
$tetik$;

-- Mevcut fonksiyonlar: eksik search_path sabitlenir. Uzantı fonksiyonlarına dokunulmaz.
do $yol$
declare r record;
begin
  for r in
    select p.oid::regprocedure as imza
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname in ('public', 'oyun')
      and p.prokind in ('f', 'p')
      and not exists (select 1 from pg_depend d where d.objid = p.oid and d.deptype = 'e')
      and not exists (
        select 1 from unnest(coalesce(p.proconfig, array[]::text[])) c
        where c like 'search_path=%'
      )
  loop
    begin
      execute format('alter function %s set search_path = oyun, public, extensions, pg_temp', r.imza);
    exception when others then
      raise warning 'search_path atlandı (%): %', r.imza, sqlerrm;
    end;
  end loop;
end
$yol$;

-- @@rpc_yuzey_izin_bas@@
-- authenticated izin listesi (893 ad). Kaynak: istemci çağrıları
-- (gelistirici/www, www, docs), önbellek listesi, eski mağaza uygulaması
-- ve PR #40 reklam_hazirla (bu dalda fonksiyon henüz yok; dizi onu da açar).
do $izin$
declare
  izin text[] := array[
    -- 02.12.2026 milletvekili ara seçimi — kalıcı usul (sql/zz_20261202_ara_mv_secim.sql)
    'ara_mv_durum', 'ara_mv_basvur', 'ara_mv_geri_cek', 'ara_mv_sirala', 'ara_mv_on_oy', 'ara_mv_teklif_adaylar', 'ara_mv_teklif_et', 'ara_mv_teklif_geri', 'ara_mv_teklif_yanit',
    'aday_teklif_durum', 'aday_teklif_uyeler', 'aday_teklif_et', 'aday_teklif_geri', 'aday_teklif_yanit', -- 25.12.2026 bütün seçimlerde adaylık teklifi
    'cb_aday_tekliflerim', 'cb_aday_teklif_cevap', 'mahkeme_aday_ol', 'mahkeme_aday_listesi', 'baro_mahkeme_ata', 'ysk_itiraz_dosyalari', 'ysk_secim_itiraz_ac', 'ysk_secim_itiraz_karar',
    'bakan_fezleke_listesi', 'bakan_fezleke_karar',
    'yarisma_durum', 'yarisma_katil', 'yarisma_soru', 'yarisma_cevap', 'yarisma_sonuc', 'yarisma_yonet', -- 09.12.2026: Siyaset Yarışması
    'genel_anket_durum', 'genel_anket_oyla', -- 17.12.2026: Genel anket
    'bakan_yrd_masam', -- 20.12.2026: Bakan yardımcısı yetki devri
    'kayit_kaynak_bildir', 'hesap_silme_nedeni', 'parti_destek_ligi', -- 09.12.2026: mağaza teşvik paketi
    'mv_fezleke_panel', 'mv_fezleke_detay', 'mv_fezleke_yaz', 'mv_fezleke_oy', 'mv_fezleke_savunma', 'mv_fezleke_itiraz', 'mv_suc_duyurusu', 'mv_duyuru_takipsiz',
    'ym_fezleke_panel', 'ym_fezleke_yaz', 'ym_fezleke_imzala', 'ym_fezleke_geri_cek', 'ym_fezleke_onerge_imzala', 'ym_fezleke_oy', 'ym_fezleke_savunma', 'borsa_etki_durum', 'ortak_cari_panel', 'ortak_cari_cek', 'ortak_cari_ode', 'sirket_fatura_kes', 'sirket_fatura_iptal', 'sirket_fatura_karar', 'sirket_kisi_ode', 'sirket_fatura_panel', 'sirket_fatura_ara', 'sirket_sube_ac_kredili', 'yatirim_kredisi_ode', 'yatirim_kredisi_panel', 'sirket_kredi_al', 'oda_panel', 'oda_ozet', 'vali_ozet', 'oda_aday_ol', 'oda_aday_cekil', 'oda_oy_ver', 'oda_aidat_ode', 'oda_erken_secim_imza', 'oda_icraat', 'sendika_panel', 'sendika_kur', 'sendika_katil', 'sendika_ayril', 'sendika_islem', 'vali_durum', 'vali_basvur', 'vali_sinav_gonder', 'vali_havuz_cik', 'vali_havuz_gir', 'vali_istifa', 'vali_ata', 'vali_teklif_yanit', 'vali_teklif_geri', 'vali_gorevden_al', 'tv_liste', 'tv_canli_ozet', 'tv_kanal_detay', 'tv_kanal_kur', 'tv_kanal_ayar', 'tv_kasa', 'tv_sunucu_teklif', 'tv_sunucu_yanit', 'tv_sunucu_bitir', 'tv_program_ac', 'tv_konuk_davet', 'tv_konuk_yanit', 'tv_detay', 'tv_yaz', 'tv_tepki', 'tv_oyla', 'tv_bitir', 'tv_reklam_ver', 'tv_reklam_kaynak', 'tv_reklam_karar', 'tv_reklam_iptal',
    -- 15.11.2026 TV 2.0 canlı yayın deneyimi (sql/209_tv_canli_yayin.sql)
    'tv_canli', 'tv_emoji', 'tv_yorum_yaz', 'tv_yorum_destek', 'tv_yorum_ekrana', 'tv_yorum_gizle', 'tv_anket_ac', 'tv_anket_oyla', 'tv_anket_kapat', 'tv_odul_koy', 'tv_reklam_arasi', 'tv_soz_iste', 'tv_soz_ver', 'tv_konuk_cikar', 'tv_takip', 'tv_hatirlat', 'tv_liste_ek', 'tv_kanal_ek', 'tv_reyting',
    'sokak_talep_sec', 'sokak_talepli_baslat', 'sokak_soz_teklif', 'sokak_soz_oyla', 'sokak_uzlasma_panel', 'sokak_hukumet_panel', 'sokak_hukumet_karar', 'sokak_karar_yanit', 'sokak_eylemler', 'sokak_eylem_baslat', 'sokak_destek', 'sokak_yanit',
    'aday_ol', 'adaylik_geri_cek', 'adaylik_vazgec', 'adayliklarim', 'adliye_af_cikar', 'adliye_beyan_ver', 'adliye_dava_geri_cek',
    'adliye_dava_ac', 'adliye_dava_ek', 'adliye_detay', 'adliye_durum', 'adliye_hakim_al', 'adliye_hakim_ata',
    'adliye_hakim_istifa', 'adliye_istinaf', 'adliye_juri_oy', 'adliye_kurum_dava_ac', 'adliye_kurum_listesi', 'adliye_mahkeme',
    'adliye_musadere_durum', 'adliye_musadere_oy', 'adliye_oy_ver', 'adliye_secim_itiraz_ac', 'adliye_secim_itiraz_karar', 'adliye_siyasi_bilgi',
    'adliye_sozcu_ata', 'adliye_tazminat_davasi_ac', 'adliye_tazminat_oy', 'adliye_temsil_yetkisi', 'adliye_yargic_oner', 'adliye_yorum_yaz',
    'admin_duyuru', 'admin_hesap_onay', 'admin_islem', 'admin_kayit_basvurulari', 'admin_kayit_karar', 'admin_kurallar',
    'sandik_ozet', -- 28.11.2026: Sandık paneli
    'basmod_ekip', 'basmod_masa_ata', 'basmod_yedek_ata', 'basmod_talimat', -- 01.12.2026: Baş moderatör ekip araçları
    'parti_kimlik_durum', 'parti_kimlik_teklif', 'parti_kimlik_oyla', 'parti_kimlik_geri_cek', -- 01.12.2026: Parti adı/renk üye oylaması
    'cb_miting_bilgi', 'cb_miting_duzenle', 'cb_miting_iptal', -- 01.12.2026: Cumhurbaşkanı adayı mitingleri
    'hukumet_sozcu_panel', 'hukumet_sozcu_adaylari', 'hukumet_sozcu_ata', 'hukumet_sozcu_teklif_geri', 'hukumet_sozcu_yanit', 'hukumet_sozcu_gorevden_al', 'hukumet_sozcu_istifa', 'hukumet_sozcu_aciklama', -- 02.12.2026: Hükümet Sözcüsü
    'sirket_kurulus_rakip', -- 29.11.2026: Şirket kur ekranında il il rakip sayısı (Destek #412)
    -- 27.11.2026 Parti Genel Merkezleri
    'genel_merkez_panel', 'genel_merkez_yukselt', 'genel_merkez_bagis',
    -- 31.12.2026: Parti Binası
    'gm_bina', 'gm_oda', 'gm_defter', 'gm_oda_yap', 'gm_ek_kat', 'gm_el_ver', 'gm_oda_oner', 'gm_hedef', 'gm_cagri', 'gm_sandiga_cagir', 'gm_bulusma_kur', 'gm_bulusma', 'gm_gider_ode', 'gm_yazi', 'gm_ders_bitir', 'gm_kol',
    -- 31.12.2026: Cumhurbaşkanlığı makam odaları ve Başdanışman
    'makam_odalari', 'makam_odam',
    'kulliye_odalar', 'basd_adaylari', 'basd_ata', 'basd_teklif_geri', 'basd_yanit', 'basd_istifa', 'basd_gorevden_al', 'basd_saat_ayarla', 'basd_masa', 'basd_randevu_yanit', 'basd_randevu_iste', 'basd_oneri_yanit', 'basd_randevu_iptal', 'basd_program_ilet', 'basd_tanitim_gordum',
    -- 29.11.2026: İşçi sendikaları
    'isen_panel', 'isen_detay', 'isen_kur', 'isen_katil', 'isen_ayril', 'isen_bagis', 'isen_baskan_islem', 'isen_aday_ol', 'isen_aday_cekil', 'isen_oy_ver', 'isen_tis_ac', 'isen_tis_isveren', 'isen_tis_arabulucu', 'isen_tis_sendika', 'isen_grev_oy', 'isen_grev_ertele', 'isen_eylem_ac', 'isen_eylem_katil', 'isen_eylem_mudahale', 'isen_uzlasma_talep', 'isen_uzlasma_hukumet', 'isen_uzlasma_sendika', 'isen_yonetim_kapat', 'isen_borc_ode',
    'masak_liste', 'masak_dosya_ac', 'masak_mali_dosya', 'masak_ayar_kaydet', 'masak_ustlen', 'masak_geri_al', 'masak_riskli', 'masak_para_izi', 'masak_aglar',
    'masak_incele_ac', 'masak_incele_liste', 'masak_incele_akis', 'masak_incele_detay', 'masak_incele_not', 'masak_incele_mesaj', 'masak_incele_dondur', 'masak_incele_karar', 'masak_incele_kapat', 'masak_incele_yeniden_ac', 'masak_incele_durum', -- 02.12.2026: MASAK oyuncu incelemesi
    'elektronik_yerli_saticilar', 'elektronik_yerli_tedarik', 'elektronik_yerli_tedarik_hedef', 'fabrika_satis_rehberi', 'fabrika_magazalara_duyur', -- 27.12.2026: listede eksikti
    'eko_toptanci_ozet', -- 03.12.2026: fabrika Toptancı Hali özeti
    'bakanlik_hukuk_panel', 'bakanlik_avukat_adaylari', 'bakanlik_avukat_teklif', 'bakanlik_avukat_yanit', 'bakanlik_avukat_teklif_geri', 'bakanlik_avukat_maas', 'bakanlik_avukat_gorevden_al', 'bakanlik_avukat_istifa', 'bakanlik_dava_avukat_ata', 'uyap_portal', -- 03.12.2026: Bakanlık hukuk müşavirliği + UYAP
    'hukuk_danismanlik_kurumlarim', 'hukuk_danismanlik_talep', 'hukuk_danismanlik_talepler', -- 04.12.2026: kurum bürodan danışmanlık teklifi ister
    'ogretici_durum', 'ogretici_isaretle', 'ogretici_odul_al', -- 04.12.2026: öğretici görevler
    'ozel_mesaj_sil', 'ozel_sohbet_sil', 'ozel_kutu_bosalt', 'sohbet_mesaj_sil', 'ozel_sohbetler_sil', -- 04.12.2026: mesaj silme + gelen kutusunu boşaltma
    'sohbet_mesaj_duzenle', 'ozel_mesaj_duzenle', 'mesaj_duzenleme_gecmisi', -- 06.12.2026: mesaj düzenleme
    'vali_kararname', 'vali_kararname_durum', 'hukuk_bakanlik_listesi', -- 08.12.2026: Valiler Kararnamesi, bakanlık danışmanlığı
    'dernek_bagis_ozet', -- 06.12.2026: derneğe bağış görünürlüğü (bağışçılar, öne çıkanlar)
    'valilik_butce', 'vali_odenek_iste', 'vali_odenek_geri_cek', 'icisleri_odenek_karar', 'icisleri_odenek_gonder', 'icisleri_odenek_geri_al', -- 04.12.2026: valilik ödeneği
    'cb_sozcu_panel', 'cb_sozcu_adaylari', 'cb_sozcu_ata', 'cb_sozcu_teklif_geri', 'cb_sozcu_yanit', 'cb_sozcu_gorevden_al', 'cb_sozcu_istifa', 'cb_sozcu_aciklama', -- 03.12.2026: Cumhurbaşkanlığı Sözcüsü
    'admin_masak', 'admin_masak_karar', 'admin_min_uygulama', 'admin_mod_kayit', 'admin_moderator_ayarla', 'admin_moderatorler',
    'admin_oyuncu', 'admin_ozet', 'admin_sikayet_karar', 'admin_sikayetler', 'admin_supheler', 'admin_transferler_sayfa',
    'ajans_aday_anketi', 'ajans_aday_cevap', 'ajans_anket_cevap', 'ajans_anket_yayimla', 'ajans_ayarla', 'ajans_gundem', 'ajans_haberler', 'ajans_kur',
    'ajans_kur_ilde', 'ajans_liste', 'ajans_onay_islem', 'ajans_puanla', 'ajans_siparis', 'ajans_yonetim', 'akis_begen',
    'admin_akis_karar', 'admin_akis_sikayetleri', 'akis_gundem', 'akis_konu', 'akis_liste', 'akis_sikayet_et', 'akis_sil', 'akis_tepki',
    'akis_yanit_yaz', 'akis_yaz', 'aktarim_hakki', 'anket_durum', 'anket_oyla', 'arsa_teklif',
    'avukat_akademiye_katil', 'avukat_buro_ac', 'avukat_buro_davet', 'avukat_buro_davet_cevap', 'avukat_buro_davetler', 'avukat_dava_durum',
    'avukat_durum', 'avukat_iller', 'avukat_istinaf', 'avukat_karsi_teklif', 'avukat_kontenjan_ayarla', 'avukat_pazarlik_karar',
    'avukat_pazarlik_liste', 'avukat_pratik_gonder', 'avukat_prim_tahsil', 'avukat_primlerim', 'avukat_ruhsat_basvur', 'avukat_ruhsat_birak',
    'avukat_ruhsat_yenile', 'avukat_savunma_ver', 'avukat_sinav_gonder', 'avukat_teklif_karar', 'avukat_teklif_ver', 'avukat_vekalet_iptal',
    'ay_raporu', 'aym_basvur', 'aym_gorus', 'aym_oy_ver', 'bagimsiz_aday_ol', 'bagimsiz_adaylik_geri_cek',
    'bagis_yap', 'bakan_adaylari', 'bakan_ata', 'bakan_gorevden_al', 'bakan_soru_sor', 'bakan_soru_yanit',
    'bakan_sorulari', 'bakan_teklif_yanit', 'bakan_tekliflerim', 'bakanlik_aciklama_yap', 'bakanlik_etkinlik_duzenle', 'bakanlik_etkinlik_katil',
    'bakanlik_etkinlikleri', 'bakanlik_gorev_odul_al', 'bakanlik_hazineye_iade', 'bakanlik_masasi', 'bakanlik_odenek_aktar', 'bakanlik_odenek_geri_cek',
    'bakanlik_odenek_iste', 'bakanlik_odenek_karar', 'bakanlik_paneli', 'bakanlik_panellerim', 'bakanlik_saha_ziyareti', 'bakanlik_teklif_durumlari',
    'balkon_durum', 'balkon_konus', 'banka', 'banka_alici', 'banka_cek', 'banka_dibs_al',
    'banka_dibs_boz', 'banka_faiz_belirle', 'banka_fast', 'banka_genel_mudurluk', 'banka_hesaplar_arasi', 'banka_kar_dagit',
    'banka_politika_kaydet', 'banka_risk_profili', 'banka_sermaye_azalt', 'banka_sermaye_koy', 'banka_sube', 'banka_yatir',
    'banka_yonetilen_liste', 'banka_yonetim_ayar_kaydet', 'banka_yonetim_panel', 'banka_yonettiklerim', 'baro_aday_ol', 'baro_adaylik_cekil',
    'baro_adli_yardim_iste', 'baro_adli_yardim_karar', 'baro_aidat_ode', 'baro_ayril', 'baro_dava_bilgi', 'baro_durum',
    'baro_gonullu', 'baro_kaydol', 'baro_mesaj_gonder', 'baro_mesaj_sil', 'baro_oy_ver', 'baro_sikayet_et', 'baro_sorusturma_ac', 'baro_savunma_ver',
    'baro_sikayet_karar', 'basarimlar', 'basin', 'basin_tiraj', 'bekleyen_islerim', 'bel_aday_destek', 'bel_destek_durum',
    'bel_destek_geri_cek', 'bel_ruhsat_basvur', 'bel_ruhsat_karar', 'bel_ruhsat_merkezi', 'bel_ruhsat_tarife_ayarla', 'belediye_ayar',
    'belediye_bina_islem', 'belediye_detay_paneli', 'belediye_duzenle', 'belediye_ekonomi_programi', 'belediye_emlak_ozet', 'belediye_hizmet',
    'belediye_is_ihale_ac', 'belediye_is_iptal', 'belediye_is_pazar', 'belediye_is_tamamla', 'belediye_is_teklif_ver', 'belediye_karnesi',
    'belediye_kredi_al', 'belediye_kredi_kapat', 'belediye_kriz_karar', 'belediye_paneli', 'belediye_sehir_paneli', 'belediye_tahvil_al',
    'belediye_tahvil_ihrac', 'belediye_tahvilleri', 'belediye_yatirim', 'belediye_yatirim_ekonomi_panel', 'beyanname_kaydet', 'bildirim_ayar_kaydet',
    'bildirim_hedefleri', 'bildirim_kutusu', 'bildirim_yayin_ozet', 'bildirim_yeniler', 'borc_affi_kanun_teklif', 'borc_affi_karar',
    'borc_affi_onizle', 'borsa_al', 'borsa_iptal', 'borsa_liste', 'borsa_sat', 'borsa_sirket',
    'bos_makam_firsatlari', 'bos_makamlar', 'butce_raporu', 'canli_yayin_ac', 'canli_yayin_bitir', 'canli_yayin_davet',
    'canli_yayin_davet_yanit', 'canli_yayin_detay', 'canli_yayin_oyla', 'canli_yayin_tepki', 'canli_yayin_yaz', 'canli_yayinlar',
    'cb_aday_belirle', 'cb_destek', 'cb_destek_secenekleri', 'cb_erken_secim_karar', 'cb_kampanya_bilgi', 'cb_kampanya_etkinlik',
    'cb_kampanya_kaydet', 'cb_seslenisler', 'cb_toren_durum', 'cb_ulusa_seslen', 'cb_yardimcilari', 'cb_yardimcisi_adaylari',
    'cb_yardimcisi_ata', 'cb_yardimcisi_bakan_denetim', 'cb_yardimcisi_gorevden_al', 'cb_yardimcisi_teklif_geri', 'cb_yardimcisi_tekliflerim', 'cb_yardimcisi_yanit',
    'cb_yemin_et', 'cb_yrd_alan_ayarla', 'cb_yrd_dosya_ac', 'cb_yrd_dosya_hatirlat', 'cb_yrd_dosya_karar', 'cb_yrd_dosya_yanitla', 'cb_yrd_panel',
    'cb_yrd_toplanti_oyla', 'cb_yrd_vekalet_ayarla', 'cek_ek_panel', 'cek_hedef_ara', 'cek_iptal_islem', 'cek_iptal_panel',
    'cek_iskonto_islem', 'cek_islem', 'cek_panel', 'cek_tazminat_ode', 'cek_ticaret_islem', 'cek_ticaret_panel',
    'cek_toptan_islem', 'cek_toptan_panel', 'cevrimici_oyuncular', 'cihaz_kaydet', 'cihaz_sil', 'cimer',
    'cimer_basvur', 'cimer_degerlendir', 'cimer_devret', 'cimer_karne', 'cimer_yanitla', 'cuzdan_hareketleri', 'denge_paneli',
    'dernek_ad_bilgi', 'dernek_ad_degistir', 'dernek_akis', 'dernek_amac_guncelle', 'dernek_ayril', 'dernek_bagis', 'dernek_baskan_devret', 'dernek_cikarilanlar', 'dernek_cikarma_kaldir', 'dernek_uye_cikar', 'dernek_detay', 'dernek_etkinlik_ac',
    'dernek_eylem', 'dernek_eylem_oku', 'dernek_faaliyetler', 'dernek_gonullu_katil', 'dernek_il_baskani_ata', 'dernek_kampanya_ac', 'dernek_kampanya_bagis',
    'dernek_kampanya_vitrin', 'dernek_katil', 'dernek_kur', 'dernek_program_baslat', 'dernek_program_katalog', 'dernek_program_katil',
    'dernek_program_ozet', 'dernek_proje_fiyatlar', 'dernek_proje_yap', 'dernek_protesto_katil', 'dernek_sube_ac', 'dernek_uye_destek_basvur',
    'dernek_uye_destek_karar', 'dernek_uye_destek_liste', 'dernek_yonetim_ata', 'dernek_ziyaret_taleplerim', 'dernek_ziyaret_tamamla', 'dernek_ziyaret_teklif',
    'dernek_ziyaret_yanit', 'dernekler', 'disiplin_baslat', 'disiplin_durum', 'disiplin_oyla', 'durum', 'istemci_hata_kaydet',
    -- 08.11.2026: Halk Hareketleri ekranlarının çağırdığı ve listede eksik kalan adlar
    'sokak_avukat_cagir', 'sokak_avukat_cevap', 'sokak_baro_ata', 'sokak_baro_gonder', 'sokak_baro_gozaltilar', 'sokak_avukat_cb_dilekce', 'sokak_cb_gozaltilar', 'sokak_cb_serbest_birak', 'cb_icisleri_gozalti_serbest', 'gozalti_gorusme_gonder', 'gozalti_gorusme_liste', 'gozalti_durumum', 'gozalti_avukat_ara', 'gozalti_avukat_cagir2', 'gozalti_avukat_yanit2', 'gozalti_baro_iste2', 'gozalti_baro_liste2', 'gozalti_baro_gonder2', 'gozalti_avukat_cekil', 'gozalti_mudafi_gecmis', 'yk_gorev_kayip_raporu', 'yk_kurum_gorev_ver', 'yk_kurum_gorev_al', 'yk_kurum_gorevleri', 'gby_yetki_ver', 'gby_yetki_al', 'parti_tuzuk_ayarla', 'parti_yetki_durum', 'il_teskilat_detay', 'il_kongre_ac', 'il_gecici_baskan_ata', 'il_baskan_gorevden_al', 'il_kongre_aday_ol', 'il_kongre_cekil', 'il_kongre_oy', 'il_yk_ekle', 'il_yk_cikar', 'kredi_ozkaynak_bilgim', 'davet_aktiflik_bilgim', 'davet_bilgim', 'davet_kodu_gir', 'admin_moderator_gorev', 'mod_gorevim', 'finans_denetim_ozet', 'mod_merkez', 'mod_ustlen', 'mod_ustlenmeler', 'mod_sohbet_nobeti', 'mod_sohbet_sekme', 'mod_uyari', 'mod_para_cezasi', 'mod_kucuk_cezalar', 'mod_dosya', 'mod_not_ekle', 'mod_talep_ac', 'mod_talepler', 'mod_talep_karar', 'mod_talep_geri_cek', 'mod_destek', 'mod_destek_yanitla', 'mod_gunluk', 'admin_mod_ekip', 'admin_mod_kaydet', 'admin_mod_sadelestir', 'ifade_cagir', 'ifade_ver', 'ifade_reddet', 'ifade_zorla_getir', 'ifade_iptal', 'ifade_cagrilari', 'bakanlik_dava_bilgi', 'bakanlik_dava_ac', 'mod_sozlesme_kabul', 'admin_mod_tarafsizlik', 'mod_inceleme_karar', 'mod_kisitlar', 'mod_kisit_uygula', 'mod_kisit_uzat', 'mod_kisit_kaldir', 'mod_icerik_toplu_gizle', 'mod_yetki_tablosu', 'kisitlarim', 'rehber_isaretle', 'rehber_odul_al', 'kademe_ozet', 'hizli_acilis_kullan', 'istihdam_panel', 'istihdam_sirket', 'istihdam_ilan_ver', 'istihdam_ilan_kapat', 'istihdam_basvur', 'istihdam_basvuru_geri', 'istihdam_basvuru_karar', 'istihdam_mesai', 'istihdam_ayril', 'istihdam_cikar', 'istihdam_maas', 'aday_vitrini', 'aday_vitrini_il', 'aday_vitrini_ara', 'bel_aday_vitrini', 'aday_lansman_hazirlik', 'aday_lansman_duzenle', 'aday_lansman_iptal', 'aday_lansman_detay', 'aday_lansman_katil', 'aday_lansman_alkis', 'aday_lansman_mesaj_yaz', 'aday_lansman_kaldir', 'aday_lansman_mesaj_sil', 'parti_aday_uye_ara', 'kursu_vitrin_baslat', 'manset_basvur', 'manset_onay_liste', 'manset_karar', 'm2_yayin_kaldir', 'm2_yayin_iptal', 'plaka_kaydet', 'mazbata_olustur', 'mazbatalar', 'kutlama_uygula', 'kutlama_goruldu', 'kongre_slogan', 'kongre_paketleri', 'hediye_kart_ver', 'parti_kart_ver', 'm2_bekleyen_uygula', 'genel_merkez', 'destekci_duvari', 'm2_genel', 'sohbet_sabitle', 'pdk_panel', 'pdk_benim', 'pdk_oner', 'pdk_myk_oy', 'pdk_savunma', 'pdk_kurul_oy', 'pdk_itiraz', 'pdk_itiraz_oy', 'pdk_aday_ol', 'pdk_aday_cekil', 'pdk_secim_oy', 'pdk_ata', 'pdk_ata_kaldir', 'istemci_bildir', 'yonetime_yaz_bilgi', 'yonetime_yaz', 'yonetime_yaz_yanit', 'yonetime_yaz_okundu', 'mod_kutu', 'mod_kutu_yanitla', 'mod_kutu_devret', 'mod_kutu_ustlen', 'yardim_yanitla', 'mod_sohbet_yaz', 'admin_akis_sikayetleri', 'admin_akis_karar', 'destek_gonder', 'kayit_basvuru_gonder', 'kayit_durumum', 'sozlesme_durumum', 'sozlesme_onayla', 'admin_kayit_karar2', 'oyuncu_ad_soyad', 'ad_soyad_belirle', 'yk_ad_soyad_degistir', 'gozalti_avukat_aciklama', 'gozalti_yetkili_liste', 'gozalti_tahliye', 'yonetim_gozalti_kota', 'yonetim_tutuklama_yap', 'yonetim_tutuklama_liste', 'yonetim_tutuklama_serbest', 'nobetci_sevk_et', 'nobetci_savunma', 'nobetci_karar', 'nobetci_panel', 'sokak_baro_iste', 'sokak_basina_aciklama', 'sokak_butce_mudahale', 'sokak_davet_gonder', 'sokak_davet_karar', 'sokak_davet_yanit', 'sokak_ek_panel', 'sokak_eylem_detay_panel', 'sokak_eylem_sonlandir', 'sokak_finans_panel', 'sokak_gozalti_hakim_incele', 'sokak_gozalti_itiraz', 'sokak_gozalti_mahkeme', 'sokak_gozalti_tazminat_tahsil', 'sokak_katil_tercih', 'sokak_koalisyon_cagri', 'sokak_koalisyon_katil', 'sokak_merkez_panel', 'sokak_olay_baslat', 'sokak_org_baslat', 'sokak_org_baslat_bildirili', 'sokak_org_baslat_kapsamli', 'sokak_org_panel', 'sokak_polis_geri_cek', 'sokak_polis_gonder',
    -- 09.11.2026 Halk Hareketleri 3.0 (supabase/migrations/20261109090000_sokak_gercek_oyuncu.sql)
    'sokak_eylemden_ayril', 'sokak_goreve_cik', 'sokak_gorusme_baslat', 'sokak_gorusme_islem', 'sokak_gorusme_panel', 'sokak_kurum_panel', 'sokak_kurum_taraf', 'sokak_gorevden_ayril', 'sokak_karsi_katil', 'sokak_taktik_yap', 'sokak_grev_cagri', 'sokak_nabiz_ver', 'sokak_yasak_koy', 'sokak_jest_yap', 'sokak_heyet_davet', 'sokak_heyet_yanit', 'sokak_heyet_rapor', 'sokak_seslenis_yap', 'sokak_seslenis_tepki', 'sokak_karsi_cagri', 'sokak_kalkan_birak', 'sokak_saha_panel',
    -- 09.11.2026 on iki yeni hükümet aracı (supabase/migrations/20261109150000_halk_hukumet_yeni_tedbirler.sql)
    'sokak_tedbir_ac', 'sokak_tedbir_hamle', 'sokak_tedbir_panel',
    -- 13.11.2026 Halk Hareketleri 5.0 · Sokağın Faturası (supabase/migrations/20261113040000_halk_ekonomi_bedeli.sql)
    'sokak_bedel_panel', 'sokak_bedel_ozet', 'sokak_bedel_islem',
    -- 13.11.2026 Halk Hareketleri 5.1 · Masa (supabase/migrations/20261113090000_halk_masa_cagri_onarim.sql)
    'sokak_masa_panel',
    -- 13.11.2026 Halk Hareketleri 5.2 · Doruk ve bireysel yaptırımlar (supabase/migrations/20261113160000_halk_doruk_bireysel.sql)
    'sokak_doruk_panel', 'sokak_doruk_ozet', 'sokak_doruk_karar', 'sokak_bireysel_ihtar', 'sokak_bireysel_geri',
    -- 13.11.2026 Oyuncu sohbet grupları (sql/200_sohbet_gruplari.sql)
    'sohbet_grup_kur', 'sohbet_grup_detay', 'sohbet_grup_ad', 'sohbet_grup_uye_ekle', 'sohbet_grup_uye_cikar', 'sohbet_grup_ayril', 'sohbet_grup_kapat',
    -- 13.11.2026 Sohbet gruplarına dışarıdan katılma (sql/201_sohbet_grup_katilim.sql)
    -- 27.11.2026 İl Başkanlığı Masası + İl Başkanlıkları (sql/zz_20261127_il_baskanligi_masasi.sql)
    'il_masa', 'il_masa_genel', 'il_masa_benim', 'il_kasa_odenek', 'il_kasa_iade', 'il_kasa_bagis', 'il_miting_duzenle', 'il_miting_iptal', 'il_stant_ac',
    'il_aciklama_yap', 'il_aciklamalari', 'il_aciklama_sil', 'il_karar_oner', 'il_karar_oy', 'il_karar_geri_cek', 'il_gm_yazi_gonder', 'il_gm_yazi_cevap',
    'il_yk_yetki', 'il_baskan_yontem_ayarla', 'il_baskan_ata',
    -- 16.11.2026 Aday belirleme yöntemi: ön seçim / Genel Başkan ataması (sql/zz_20261116_aday_belirleme_dhondt.sql)
    'parti_kur_aday_yontem', 'parti_aday_yontem_ayarla', 'parti_aday_panel', 'parti_aday_il', 'parti_aday_ata',
    'sohbet_grup_kesfet', 'sohbet_grup_katilim_iste', 'sohbet_grup_istek_iptal', 'sohbet_grup_istek_karar', 'sohbet_grup_gorunurluk',
    'sokak_sohbet_oku', 'sokak_sohbet_yaz', 'sokak_meydan_islem', 'sokak_meydan_panel', 'sokak_kriz_harita', 'sokak_denetim_oku',
    'sokak_sert_islem', 'sokak_sert_panel',
    'sokak_eylem_merkezi', 'sokak_eylem_merkezi_islem',
    'sokak_katilim_ayril', 'sokak_katilim_liste', 'sokak_hamle_kisi_katil',
    'sokak_cagri_ac', 'sokak_cagri_imza', 'sokak_cagri_tamamla', 'sokak_denge_panel',
    'sokak_kaynak_aktar', 'sokak_kaynak_ozet',
    -- 09.11.2026 Halk Hareketleri 4.0 Eylem Meydanı (supabase/migrations/20261109270000_halk_eylem_meydani.sql)
    'sokak_eylem_akis', 'sokak_sohbet_akis', 'sokak_sohbet_sabitle', 'sokak_sohbet_tepki', 'sokak_sirket_ara',
    'ek_is_baslat', 'ek_is_ozet', 'ek_is_paneli', 'ek_is_ucret_al', 'eko_emlak_islem', 'eko_emlak_panel', 'eko_gunluk_kar_cek',
    'eko_islem', 'eko_magaza_hazirla', 'eko_otomasyon_ayarla', 'eko_otomasyon_panel', 'eko_otomasyon_toplu', 'eko_panel', 'eko_ticaret_islem',
    'eko_ticaret_panel', 'eko_vergi_kanun_teklif', 'eko_vergi_panel', 'ekonomi_yasa_durum', 'ekonomi_yasa_teklif', 'emlak_pazarlik_alici_yanit',
    'emlak_pazarlik_satici_yanit', 'emlak_pazarlik_teklif', 'emlak_pazarliklarim', 'engel_kaldir', 'engelle', 'engellenenler',
    'erken_secim_oy', 'erken_secim_teklif', 'fiyat_tarifesi', 'kurulus_canli_kurallar', 'gazete', 'gazete_abone_ol',
    'gazete_ayar', 'gazete_yazi_geri_cek', 'gazete_detay', 'gazete_kose_yorum_sil', 'gazete_kose_yorum_yaz', 'gazete_kose_yorumlar', 'gazete_kur',
    'dergi_raf', 'dergi_kur', 'dergi_sayi_yayinla', 'dergi_sayi_detay', 'dergi_sayi_satinal', 'dergi_kapat',
    'gazete_para_cek', 'gazete_yayinla', 'gazete_yazar_cikar', 'gazete_yazar_teklif', 'gazete_yazar_yanit', 'gby_ata',
    'gby_gorev_ver', 'gby_gorevleri', 'gby_miting_yetkisi', 'gecmis_secimler', 'genel_baskanlik_uslen', 'genel_kurul_ac',
    'genel_kurul_oy', 'gensoru_oy', 'gensoru_ver', 'golge_ata', 'golge_kabine', 'golge_rapor_yaz',
    'gorev_odul_al', 'gorevlerim', 'grup_duyuru_yayinla', 'grup_duyurulari', 'grup_karar', 'gun_ozeti',
    'gundem_dernek_secimler', 'haberler', 'haftanin_ozeti', 'halka_arz_baslat', 'halka_arz_basvur', 'halka_arz_durum',
    'halka_arz_hesapla', 'halka_arz_iptal', 'halka_arz_liste', 'halka_arz_talep', 'halka_arz_talep_geri', 'harita',
    'hayat', 'hesabimi_sil', 'hukuk_is_davet', 'hukuk_is_iptal', 'hukuk_is_olustur', 'hukuk_is_sun',
    'hukuk_is_teklif_karar', 'hukuk_is_teklif_ver', 'hukuk_islerim', 'hukumet_destek_cek', 'hukumet_guven_oy', 'hukumet_teklif',
    'hukumet_teklif_yanit', 'ib_eft', 'ib_havale', 'ib_hesap_ozet', 'ib_pos_nakit_ode', 'ib_vadesiz_islem',
    'icra_baslatilabilir', 'icra_dosya_panel', 'icra_haczet', 'icra_ihale_sonuclandir', 'icra_ihale_teklif', 'icra_ihale_tem_iade',
    'icra_itiraz_et', 'icra_itiraz_karar', 'icra_takip_ac', 'icra_varliklar', 'icraat_yap', 'ideoloji_durum',
    'ideoloji_oyla', 'ideoloji_teklif_ver', 'ihale_ac', 'ihale_ekrani', 'ihale_iptal', 'ihale_teklif',
    'ihale_teklif_geri', 'ihale_yontem', 'ihaleler', 'il_bagis', 'il_bagis_durum', 'il_degistir',
    'il_detay', 'il_ruhsat_ayarla', 'il_tasinma_bilgisi', 'ilan_detay', 'ilan_duzenle', 'ilan_favori',
    'ilan_hemen_al', 'ilan_hesabim', 'ilan_kaldir', 'ilan_karsi_yanit', 'ilan_meydani', 'ilan_one_cikar',
    'medya_devir_teklif', 'medya_devir_iptal', 'medya_devir_yanit', 'medya_devirlerim',
    'ilan_sirket_raporu', 'ilan_teklif_geri_cek', 'ilan_teklif_ver', 'ilan_teklif_yanit', 'ilan_varliklarim', 'ilan_ver',
    'ilk_adimlar', 'internet_banka_hesaplarim', 'istifa', 'ittifak_ayril', 'ittifak_bilgi', 'ittifak_davet',
    'ittifak_davet_yanit', 'ittifak_kur', 'ittifak_masasi', 'ittifak_ortak_aday_iptal', 'ittifak_ortak_aday_teklif', 'ittifak_ortak_aday_yanit',
    'ittifak_teklif', 'kabine', 'kamu_butce_dagit', 'kamu_butce_panel', 'kamu_kurum_islem', 'kamu_kurum_panel',
    'kamu_toptan_islem', 'kamu_toptan_panel', 'kanun_cb_karar', 'kanun_detay', 'kanun_geri_cek', 'kanun_imza',
    'kanun_oy', 'kanun_teklif', 'kanunlar', 'kapi_kapi', 'kapi_kapi_haklarim', 'kararname_cikar',
    'kararnameler', 'kart_basvur', 'kart_basvuru_karar', 'kart_belge_iste', 'kart_belge_yanit', 'kart_dondur',
    'kart_nakit_avans', 'kart_ode', 'kart_odul_al', 'kart_panel', 'kart_pos_bekleyen', 'kart_pos_iade',
    'kart_pos_yanit', 'kasa_gizlilik_ayarla', 'kasa_gizlilik_listem', 'kayit_basvur', 'kazikazan_durum', 'kazikazan_oyna',
    'kimlik_guncelle', 'kimlikler', 'koalisyon_durum', 'koalisyon_sonlandir', 'koalisyon_teklif', 'koalisyon_yanit',
    'konkordato_ekrani', 'kredi_cek', 'kredi_ode', 'kredi_uygunluk', 'kriz_ayar_degistir', 'kriz_karar_ver',
    'kriz_merkezi', 'kursu_akis', 'kursu_alinti', 'kursu_ara', 'kursu_ben', 'kursu_bildirimler',
    'kursu_etiket', 'kursu_gonderi', 'kursu_gundem', 'kursu_profil', 'kursu_profil_guncelle', 'kursu_sabitle',
    'kursu_takip_et', 'kursu_takip_listesi', 'kursu_yp', 'kurucu_davet_ekle', 'kurucu_davet_yanit', 'kurucu_davetlerim',
    'kurucu_katki', 'maas_durum', 'maas_oyla', 'maas_teklif_ver', 'magaza_durum', 'magaza_rozetler', 'magaza_unvan_sec', 'magaza_parti_kimlik_uygula', 'kad_degistir',
    'mahkeme_azil_oy', 'mahkeme_azil_teklif', 'mahkeme_meclis_oy', 'meclis', 'meclis_aday_ol',
    'meclis_baskanlik', 'meclis_ihtar', 'meclis_oturum', 'meclis_oy', 'meclis_projeksiyon', 'meclis_rehber',
    'meclis_sandalye', 'meclis_vekiller', 'meclis_yoklama', 'mentor_birak', 'mentor_durum', 'mentor_gonullu_ol',
    'mentor_sec', 'merkez_bankasi', 'mesaj_tepki_ver', 'mesaj_tepkileri', 'meslek_dukkan_ac', 'meslek_dukkan_kapat', 'meslek_kasa',
    'meslek_komisyon_ayarla', 'meslek_makas_ayarla', 'meslek_panel', 'meslek_stok_tedarik', 'meslek_ticaret', 'mevzuat',
    'mevzuat_onizle', 'milletvekili_ozgecmis', 'miting_bilet_al', 'miting_bilet_bilgi', 'miting_duzenle', 'miting_haklarim',
    -- 29.12.2026 Yaşayan Meydan (zz_20261229_meydan_canli.sql)
    'meydan_canli',
    -- 29.12.2026 Meclis Salonu (zz_20261229_meclis_salonu.sql)
    'meclis_salonu',
    'miting_katil', 'miting_konus', 'miting_meydan', 'miting_otobus_bilgi', 'miting_otobus_kaldir', 'miting_otobus_yer_ayirt',
    'miting_slogan_at', 'miting_tepki', 'mitingler', 'mulk_il_satin_al', 'mulk_il_stok', 'mulk_ilan_iptal',
    'mulk_ilan_satin_al', 'mulk_ilan_ver', 'mulk_liste', 'mulk_pazar', 'mulk_satin_al', 'musahit_ata',
    'musahit_kaldir', 'musahit_paneli', 'musahit_sandik', 'musahit_tutanak', 'muzayede_bagis', 'muzayede_eve_sat',
    'muzayede_koleksiyonum', 'muzayede_lot', 'muzayede_lot_ac', 'muzayede_lot_iptal', 'muzayede_pey', 'muzayede_salon',
    'muzayede_sergi', 'muzayede_siralama', 'mv_ortak_liste_gorunum', 'mv_ortak_liste_iptal', 'mv_ortak_liste_teklif', 'mv_ortak_liste_yanit',
    'npc_isletme_islem', 'npc_isletme_panel', 'ortak_sirket_devir_iptal', 'ortak_sirket_devir_karar', 'ortak_sirket_devir_teklif', 'ortak_sirket_kur_iptal',
    'ortak_sirket_kur_karar', 'ortak_sirket_kur_tamamla', 'ortak_sirket_kur_teklif', 'ortak_sirket_panel', 'oturum_kaydet', 'oy_ver',
    'oyb_bilgi_bekleyen', 'oyb_bilgi_dokumu', 'oyb_bilgi_talep', 'oyb_bilgi_yanit', 'oyb_hesap_ac', 'oyb_hesap_bilgi_dokum',
    'oyb_hesap_bilgi_iste', 'oyb_hesap_bilgi_yanit', 'oyb_hesap_kapat', 'oyb_icra_baslat', 'oyb_icra_dosyalar', 'oyb_icra_haciz_al',
    'oyb_icra_haciz_liste', 'oyb_icra_haciz_sec', 'oyb_icra_itiraz', 'oyb_icra_karar', 'oyb_icra_savun', 'oyb_kredi_basvur',
    'oyb_kredi_basvuru_iptal', 'oyb_kredi_cek', 'oyb_kredi_ekler', 'oyb_kredi_erken_kapat', 'oyb_kredi_faiz_ayarla', 'oyb_kredi_karar',
    'oyb_kredi_masasi', 'oyb_kredi_ode', 'oyb_kredi_plan', 'oyb_kredi_teklif_iptal', 'oyb_kredi_teklif_ver', 'oyb_kredi_teklif_yanit',
    'oyb_liste', 'oyb_mevduat_cek', 'oyb_oran_ayarla', 'oyb_paket_kaydet', 'oyb_paket_sil', 'oyb_portfoy',
    'oyb_teklif', 'oyb_urun_ayarla', 'oyb_urunler', 'oyb_yatir', 'oyb_yonetim', 'oyuncu_arama',
    'oyuncu_kart', 'oyuncu_nisanlari', 'oyuncu_parti_gecmisi', 'ozel_ac', 'ozel_liste', 'ozel_oku', 'ozel_yasa_durum',
    'ozel_yasa_teklif', 'ozel_yanitla', 'ozel_yaz', 'para_gonder', 'parti_aciklama_sil', 'parti_aciklama_yap', 'parti_aciklamalari',
    'parti_ad_degistir', 'parti_ad_ozel_hakki', 'parti_aday_kart', 'parti_aday_tanit', 'parti_amblem_degistir', 'parti_birlesme_iptal',
    'parti_birlesme_teklif', 'parti_birlesme_yanit', 'parti_destek', 'parti_detay', 'parti_finans_bagis', 'parti_finans_durum',
    'parti_finans_emir', 'parti_finans_kampanya', 'parti_gecisleri', 'parti_hedefleri', 'parti_il_uyeleri', 'parti_il_uye_listesi', 'parti_isbirligi_durum',
    'parti_kasa', 'parti_kasa_defteri', 'parti_kimlik_ayarla', 'parti_kimlikleri', 'parti_kur_baslat', 'parti_kur_iptal',
    'parti_kur_tamamla', 'parti_miting_bilgi', 'parti_miting_duzenle', 'parti_sozcu_bilgi', 'parti_sozcu_kursu_yetki', 'parti_tuzuk', 'parti_tuzuk_oyla',
    'parti_tuzuk_teklif', 'parti_ucret_ayarla', 'parti_ucret_tarife', 'parti_yetkilerim', 'partiden_ayril', 'partiler',
    'partiye_katil', 'pazar_ayarla', 'pazar_danisman', 'pazar_detay', 'pazar_harita', 'pazar_katalog',
    'pazar_otopilot', 'pazar_sirket_kur', 'pazar_tasi', 'piyasa_durum', 'piyasa_emir', 'piyasa_panosu',
    'piyasa_raporu', 'politika_ayarla', 'politika_onizle', 'pos_banka_otomatik', 'pos_banka_panel', 'pos_basvur',
    'pos_basvuru_karar', 'pos_satis_talep', 'ppk_faiz_karari', 'profil_olustur', 'referandum_detay', 'referandum_oy',
    'referandumlar', 'rekabet_ac', 'rekabet_ekrani', 'rekabet_paneli', 'reklam_al', 'reklam_hazirla', 'reklam_odul',
    'resmi_gun_mesaj_yaz', 'resmi_gunler', 'resmi_program_katil', 'resmi_program_panel', 'resmi_program_yap', 'resmi_programlar',
    'rozet_tak', 'rozetler', 'secim_ayrintili_sonuclar', 'secim_detay', 'secim_gecesi', 'secim_gecesi_aktif', 'secim_gecesi_aktif_bel', 'secim_sonuc_vitrini',
    'sektor_politika_ayarla', 'serbest_bagis', 'sigorta_afet_panel', 'sigorta_isletme_panel', 'sigorta_isletme_police_al', 'sigorta_mulk_onar',
    'sigorta_mulk_police_al', 'sikayet_et', 'siralamalar', 'sirket_as_donustur', 'sirket_finans_ozeti', 'sirket_hisse_ilan_al',
    'sirket_hisse_pazar', 'sirket_insaat_portfoyu', 'sirket_insaat_ruhsat_teklif', 'sirket_insaat_ruhsatli_baslat', 'sirket_insaat_teklif', 'sirket_kar_birikim_ayarla',
    'sirket_kar_payi', 'sirket_kar_tercihleri', 'sirket_karnesi', 'sirket_kasa_bilgi', 'sirket_kasa_yatir', 'sirket_konkordato_ilan',
    'sirket_kur', 'sirket_kur_aktif', 'sirket_kur_aktif_ilde', 'sirket_kur_ilde', 'sirket_liste', 'sirket_parti_bagis',
    'sirket_pay_kabul', 'sirket_pay_teklif', 'sirket_reklam_ayarla', 'sirket_satiliga_cikar', 'sirket_satilik_al', 'sirket_satis_raporu',
    'sirket_sermaye_artir', 'sirket_sube_ac_ilde', 'sirket_sube_finans', 'sirket_sube_teklif', 'sirket_vitrini', 'sirket_yerleri',
    'siyaset_merkezi_ozet', 'siyasi_bagislar', 'siyasi_hafta', 'siyasi_sistem', 'sohbet_oku', 'sohbet_ozet',
    'sohbet_ac', 'sohbet_yanitla', 'sohbet_yaz', 'sos_dernek_durum', 'sos_dilekce_gonder', 'sos_dilekce_yanit', 'sos_dilekceler', 'sos_duello_davet',
    'sos_duello_konus', 'sos_duello_oyla', 'sos_duellolar', 'sos_haber_cevapla', 'sos_haber_hedefle', 'sos_haberler',
    'sos_imza_baslat', 'sos_imza_kampanyalari', 'sos_parti_imza_durum', 'sos_parti_imzala', 'sos_roportaj_davet', 'sos_roportaj_yanit',
    'sos_roportajlar', 'spk_ekrani', 'spk_inceleme_ac', 'spk_karar', 'stant_ac', 'stant_cevapla',
    'stant_gonullu_ol', 'stant_ziyaret', 'stantlar', 'surum', 'tanitim_tamam', 'tarih_arsivi',
    'tcmb_baskan_ata', 'tcmb_baskan_gorevden_al', 'tcmb_teklif_yanit', 'tebrik_et', 'teskilat_ac2', 'teskilat_gorev_al',
    'teskilat_gorev_ver', 'teskilatlar', 'ticaret_gecmisim', 'topla', 'uc_etkinlik_iptal', 'uc_etkinlik_islem',
    'uc_etkinlik_panel', 'uc_kitap_islem', 'uc_kitap_panel', 'kutuphanem', 'kutuphane_oku', 'magaza_satis_tavani', 'kitap_rekabet', 'kitap_imza_islem', 'uc_medya_bagis', 'uc_medya_panel', 'uc_tarim_islem',
    'uc_tarim_panel', 'ulke_karnesi', 'uygulama_ayar', 'uzaktan_kontrol_ayarla', 'uzaktan_kontrol_ayarlari', 'uzaktan_kontrol_durum',
    'uzaktan_kontrol_yayin', 'vaat_hesapla', 'vaat_secenekleri', 'vaat_yaz', 'vaatlerim', 'vadeli_ac',
    'vadeli_boz', 'varlik_fonu_aktar', 'vatandaslik', 'vekalet_paneli', 'vergi_kanun_teklif', 'vergi_karnem',
    'vergi_rehberi', 'yatirim_kasam', 'yatirim_pazar_islem', 'yatirim_pazar_panel', 'yayin_gonder', 'yayin_haklari',
    'yk_ad_degistir', 'yk_adaylik_yasagi', 'yk_bildirim', 'yk_degisiklikler', 'yk_engel_kaldir', 'yk_engelle',
    'yk_ek_is_ayar', 'yk_ek_is_kaydet', 'yk_ek_is_liste', 'yk_ek_is_sil',
    'yk_geri_al', 'yk_il_degistir', 'yk_kasa', 'yk_kidem', 'yk_makam_al', 'yk_makam_ver',
    'yk_makamlar', 'yk_motor_calistir', 'yk_oyuncu', 'yk_oyuncular', 'yk_ozet', 'yk_para',
    'yk_parti_degistir', 'yk_parti_gorev_al', 'yk_satir_kaydet', 'yk_satir_sil', 'yk_satislar', 'yk_secimler',
    'yk_sistem_hatalari', 'yk_sustur', 'yk_tablo', 'yk_tablolar', 'yk_uygulama_ayar_kaydet', 'yk_uygulama_ayarlari',
    'yonetim_hediyeleri', 'yurutme_butce_masasi',
    -- 161 (02.11.2026) il ekonomisi
    'il_ekonomi_bilgi', 'il_ekonomi_liste',
    -- 164 · Süper Yönetici Portalı (docs/yonetim/): gövdeler oyun.yp_sahip() ile açılır (yönetici + aal2).
    'yp_ben', 'yp_islemler', 'yp_onizle', 'yp_oy_teshis', 'yp_oyuncu_ara', 'yp_pano',
    'yp_secim', 'yp_secimler', 'yp_sozluk', 'yp_uygula',
    -- 168 · Portal aşama 2: oyuncu listesi ve oyuncu dosyası
    'yp_oyuncu', 'yp_oyuncular',
    -- 171 · Portal aşama 3: canlı ayarlar
    'yp_ayar_gecmis', 'yp_ayarlar',
    -- 172 · Portal aşama 4: siyaset ve ekonomi
    'yp_dernekler', 'yp_ekonomi', 'yp_parti', 'yp_siyaset', 'yp_sirketler',
    -- 173 · Portal aşama 5: duyuru, olay, destek (+ oyuncunun destek talebi)
    'yp_destek', 'yp_duyurular', 'yp_olaylar', 'destek_gonder', 'destek_taleplerim',
    -- 174 · Portal aşama 6: sistem, tutarlılık, asistan kaydı
    'yp_asistan_gecmis', 'yp_asistan_kaydet', 'yp_sistem', 'yp_tutarlilik',
    -- 175 (07.11.2026) afiş stüdyosu ve reklam panoları
    'pano_vitrin', 'pano_merkez', 'afis_kaydet', 'afis_sil', 'pano_teklif', 'pano_kirala', 'pano_begen', 'pano_sikayet', 'pano_il_tarife', 'pano_kaldir', 'pano_sikayet_kapat',
    -- 176 (07.11.2026) pano işletme hakkı ihalesi
    'pano_teklif_v2', 'pano_kirala_v2', 'pano_ihale_teklif_ver', 'pano_isletme_fiyat', 'pano_ihale_merkez',
    -- 165 (06.11.2026) seçim gecesi canlı yayını
    'secim_yayini', 'secim_yayini_tekrar',
    -- Kurum adına Kürsü gönderisi (17.11.2026)
    'kursu_kurumsal_kimlikler', 'kursu_kurumsal_yaz', 'kursu_kurumsal_ilisik_yaz',
    -- 23.11.2026 Cihaz yasağı (sql/zz_20261123_cihaz_yasak.sql): görerek kayıt kararı, yasaklı cihazlar ekranı
    'mod_kayit_karar', 'mod_cihaz_yasaklari', 'mod_cihaz_yasak_ayarla',
    -- 21.12.2026 Ad soyad / kullanıcı adı reddi ve moderatör ad değiştirme (sql/zz_20261221_ad_kad_red_duzelt.sql)
    'mod_kayit_karar_hedef', 'mod_ad_reddet', 'mod_ad_soyad_degistir', 'mod_kad_degistir',
    -- 23.11.2026 Oyuncuya özel mesaj / yazılı uyarı (sql/zz_20261123_mod_oyuncuya_yaz.sql)
    'mod_oyuncuya_yaz',
    -- 23.11.2026 TV yayını kesme / kanal kapatma (sql/zz_20261123_mod_tv_kapat.sql)
    'mod_tv_liste', 'mod_tv_yayin_kes', 'mod_tv_kanal_kapat', 'mod_tv_kanal_ac',
    -- 23.11.2026 Medya ve yayın denetimi + kurum denetimi çekirdeği (sql/zz_20261123_medya_denetimi.sql)
    'mod_sohbet_dizin', 'mod_pano_sikayetleri',
    'mod_medya_akis', 'mod_medya_kaldir', 'mod_medya_geri_yukle', 'mod_icerik_kaldir', 'mod_icerik_geri_yukle', 'mod_kursu_kaldir', 'mod_kursu_kaldirilanlar',
    'mod_kurum_ara', 'mod_kurum_dosya', 'mod_kurum_durdur', 'mod_kurum_durdurma_kaldir', 'mod_kurum_durdurma_karar',
    'mod_kurum_durdurmalar', 'mod_kurum_ad_duzelt',
    -- 23.11.2026 Gazete/dergi kapatma (sql/zz_20261123_mod_kurum_kapat.sql)
    'mod_kurum_kapat', 'mod_kurum_ac', 'mod_kurum_kapatma_bilgi',
    -- 24.11.2026 Genel Kurul söz hakkı (sql/zz_20261124_meclis_soz.sql)
    'meclis_soz_durum', 'meclis_soz_iste', 'meclis_soz_vazgec', 'meclis_soz_karar',
    -- 26.11.2026 Yönetim adına yazılan sohbet mesajını silme (sql/zz_20261126_mod_sohbet_sil.sql)
    'mod_sohbet_sil',
    -- 27.11.2026 TBMM Genel Kurul salonu (sql/zz_20261127_tbmm_genel_kurul.sql)
    'gk_durum', 'gk_salon_harita', 'gk_birlesimler', 'gk_tutanak_oku', 'gk_soz_iste', 'gk_soz_geri', 'gk_kursu_cik', 'gk_konus', 'gk_konusma_bitir',
    'gk_laf', 'gk_tepki', 'gk_buradayim', 'gk_oy', 'gk_karar_yeter_iste', 'gk_andic', 'gk_gundem_disi_iste', 'gk_grup_onerisi_ver', 'gk_grup_onerisi_geri',
    'gk_kapali_oturum_iste', 'gk_gg_ver', 'gk_gg_imza', 'gk_gg_liste', 'gk_gg_geri', 'gk_birlesim_ac', 'gk_soz_ver', 'gk_soz_reddet', 'gk_soz_sira',
    'gk_ek_sure', 'gk_sozu_kes', 'gk_ara_ver', 'gk_gundem_gec', 'gk_oylamaya_sun', 'gk_yoklama_iste', 'gk_zil', 'gk_disiplin', 'gk_acik_oturum',
    'gk_gundem_disi_sec', 'gk_olaganustu_cagir', 'gk_tutanak_kaldir',
    -- 22.12.2026 Genel Kurul devam cetveli (sql/zz_20261222_gk_devam_cetveli.sql)
    'gk_devam_cetveli',
    -- 22.12.2026 Oy cetveli + vekilin devam/ödenek durumu (sql/zz_20261222_gk_oy_cetveli.sql)
    'gk_oy_cetveli', 'gk_devam_durumum',
    -- 27.11.2026 Komisyonlar, denetim yolları, dilekçe, halk buluşması, vekil karnesi (sql/zz_20261127_tbmm_denetim_vekil.sql)
    'komisyonlar', 'komisyon_katil', 'komisyon_ayril', 'komisyon_baskan_oy', 'komisyon_kanun', 'komisyon_oy', 'komisyon_rapor', 'komisyon_uye_cikar', 'komisyon_havale',
    'meclis_arastirmalar', 'meclis_arastirma_detay', 'meclis_arastirma_ver', 'meclis_arastirma_imza', 'meclis_arastirma_geri_cek', 'meclis_arastirma_oy',
    'meclis_arastirma_uye_ol', 'meclis_arastirma_baskan_oy', 'meclis_arastirma_davet', 'meclis_arastirma_cevap', 'meclis_arastirma_rapor', 'meclis_arastirma_serh',
    'vekil_oy_kaydi', 'kom_salon', 'kom_konus', 'tbmm_dilekce_ver', 'tbmm_dilekceler', 'tbmm_dilekce_karar', 'tbmm_dilekce_bakan_cevap',
    'tbmm_soru_ver', 'tbmm_soru_cevapla', 'tbmm_sorular', 'hb_planla', 'hb_iptal', 'hb_liste', 'hb_detay', 'hb_katil', 'hb_soru_sor', 'hb_soru_begen',
    'hb_yanitla', 'hb_puanla', 'hb_kaldir', 'hb_soru_kaldir', 'tbmm_vekil_karne', 'tbmm_meclis_siralama', 'tbmm_ozet',
    -- 03.12.2026 Şirket adı değiştirme (sql/zz_20261203_sirket_ad_degistir.sql)
    'sirket_ad_bilgi', 'sirket_ad_degistir',
    -- 24.12.2026 Gazete/TV adı değiştirme (sql/zz_20261224_medya_ad_degistir.sql)
    'medya_ad_degistir',
    -- 03.12.2026 Valilik görev masası ve İl Koordinasyon Kurulu (sql/zz_20261203_vali_gorevleri.sql)
    'vali_masa', 'vali_gorev_tamamla', 'vali_kurul_ac', 'vali_kurul_davetlerim', 'vali_kurul_katil', 'vali_karneler',
    -- 11.12.2026 Yük kalkanı 2 (sql/zz_20261211_kalkan2_altyapi.sql): PostgREST ön-istek kancası. HER istekte, isteğin
    -- rolüyle çağrılır; listeden çıkarsa ya da izni alınırsa BÜTÜN istekler "permission denied" ile düşer. Silmeyin.
    -- 16.12.2026 Kıdem cezaları (sql/zz_20261216_kidem_dusus.sql)
    'kidem_ceza_kurallari', 'kidem_sicilim', 'yk_kidem_ceza_iade', 'yk_kidem_ceza_oran',
    -- 20.12.2026 Adliye delil dosyası (sql/zz_20261220_adliye_delil.sql). *_dosya_* ikisi Storage politika koşuludur; silmeyin.
    'adliye_delil_liste', 'adliye_delil_foto_hazirla', 'adliye_delil_foto_onayla', 'adliye_delil_kayit_ekle', 'adliye_delil_kaldir',
    'adliye_delil_bildir', 'adliye_delil_davalarim', 'adliye_delil_para_hareketlerim',
    'adliye_delil_dosya_yuklenebilir', 'adliye_delil_dosya_gorebilir',
    -- 20.12.2026 Destek masasına delil (sql/zz_20261220_destek_delil.sql)
    'destek_ek_liste', 'destek_ek_sayilar', 'destek_ek_foto_hazirla', 'destek_ek_foto_onayla', 'destek_ek_kayit_ekle', 'destek_ek_kaldir', 'destek_ek_taleplerim',
    -- 21.12.2026 Parti logosu (sql/zz_20261221_parti_logo.sql). parti_logo_dosya_yuklenebilir Storage politika koşuludur; silmeyin.
    'parti_logo_durum', 'parti_logo_hazirla', 'parti_logo_gonder', 'parti_logo_geri_cek', 'parti_logo_kaldir', 'parti_logolari',
    'parti_logo_dosya_yuklenebilir', 'mod_parti_logo_liste', 'mod_parti_logo_sayi', 'mod_parti_logo_karar', 'mod_parti_logo_kaldir',
    -- 21.12.2026 Parti sosyal medya hesapları (sql/zz_20261221_parti_sosyal.sql)
    'parti_sosyal', 'parti_sosyal_gonder', 'parti_sosyal_geri_cek', 'parti_sosyal_kaldir',
    'mod_parti_sosyal_sayi', 'mod_parti_sosyal_liste', 'mod_parti_sosyal_karar', 'mod_parti_sosyal_kaldir',
    -- 21.12.2026 Kurum sosyal medya hesapları (sql/zz_20261221_kurum_sosyal.sql)
    'kurum_sosyal_hepsi', 'kurum_sosyal_durum', 'kurum_sosyal_gonder', 'kurum_sosyal_geri_cek', 'kurum_sosyal_kaldir',
    'mod_sosyal_sayi', 'mod_sosyal_liste', 'mod_sosyal_karar', 'mod_sosyal_kaldir',
    -- 22.12.2026 Genel Başkanlık Makamı (sql/zz_20261222_genel_baskanlik_makami.sql); yalnız okur
    'gbm_panel', 'gbm_kadro', 'gbm_cv', 'gbm_medya',
    -- 27.12.2026 Karakter, mağaza, makam odası, albüm (sql/zz_20261227_karakter_magaza.sql)
    'krk_durum', 'krk_katalog', 'krk_olustur', 'krk_satin_al', 'krk_giy', 'krk_kombin', 'krk_oda', 'krk_makam', 'krk_foto_iste', 'krk_foto_yanit', 'krk_foto_ayar',
    -- 30.12.2026 Hatıra fotoğrafı (sql/zz_20261230_hatira_foto.sql)
    'ani_anit', 'ani_heyet_oneri', 'ani_anit_basla', 'ani_oda', 'ani_gel', 'ani_iptal', 'ani_defter', 'ani_defter_yaz', 'ani_defter_bekleyen', 'ani_defter_karar', 'ani_merdiven', 'ani_grup_cagir', 'ani_tek', 'ani_liste', 'ani_album', 'ani_cik', 'ani_paylas', 'ani_ekler', 'ani_mod_kaldir', 'ani_gorusme', 'ani_gorusme_iste', 'ani_gorusme_yanit', 'ani_kaynak_paylas',
    'cicek_vitrin', 'cicek_gonder', 'cicek_kapi', 'cicek_ekle', 'cicek_alkisla', 'cicek_gelen', 'cicek_giden', 'cicek_tesekkur', 'cicek_geri', 'cicek_ayar', 'cicek_kampanyalar', 'cicek_bagis', 'cicek_dukkanim', 'cicek_dukkan_ac', 'cicek_stok_al', 'cicek_fiyat', 'cicek_kasa', 'cicek_dukkan_kapat', 'cicek_ozet', 'cicek_kaldir', 'carsi_vitrin', 'carsi_al', 'carsi_toptanci_al', 'carsi_iade', 'carsi_arac_al', 'carsi_garaj', 'carsi_garajim', 'carsi_arac_yeni', 'carsi_arac_sat', 'carsi_arac_borc', 'carsi_plaka_tak', 'carsi_plaka_ana', 'carsi_plaka_sec', 'carsi_plaka_ek', 'carsi_gelis', 'carsi_binek_sec', 'ani_arabalarim', 'ani_araba_cek', 'ani_satis_iste', 'ani_satis_yanit', 'oto_parti', 'oto_parti_uyeler', 'oto_parti_al', 'oto_parti_tahsis', 'oto_parti_sat', 'oto_ozet', 'oto_ilanlar', 'oto_kiraliklar', 'oto_kirala', 'oto_filo', 'oto_filo_al', 'oto_filo_ilan_al', 'oto_filo_ayar', 'oto_filo_sat', 'carsi_galeriler', 'carsi_arac_kirala', 'carsi_bayi', 'carsi_bayi_ayar', 'carsi_gelenler',
    -- 30.12.2026 Öneri paketi 1 (sql/zz_20261230_oneri_paketi_1.sql)
    'pazar_tasi_iller', 'sohbet_ustlerim', 'sohbet_ust_ayarla', 'sohbet_davetlerim', 'sohbet_ekim', 'sohbet_davet_yanit', 'sohbet_davet_tercih', 'parti_gece_durum', 'parti_gece_ayar', 'kursu_takipci_cikar', 'il_baskan_tekliflerim', 'il_baskan_teklif_yanit', 'il_baskan_istifa', 'adliye_dava_ara', 'kitap_satis_dokum',
    -- 31.12.2026 Oyuncu önerileri 1 (sql/zz_20261231_oyuncu_onerileri_1.sql)
    -- 31.12.2026 Devlet Satışı (sql/zz_20261231_devlet_satisi.sql)
    'devlet_satis_ekrani', 'devlet_satis_lot', 'devlet_satis_teklif',
    -- 31.12.2026 Seçim Ofisi (sql/zz_20261231_secim_ofisi.sql)
    'ofs_ozet', 'ofs_liste', 'ofs_gir', 'ofs_akis', 'ofs_cik', 'ofs_ac', 'ofs_esya_al', 'ofs_slogan', 'ofs_kapi', 'ofs_kisiler', 'ofs_davet_et', 'ofs_davet_yanit', 'ofs_basin_liste', 'ofs_etkinlik_ac', 'ofs_gelecegim', 'ofs_etkinlik_bitir', 'ofs_yaz', 'ofs_cevap', 'ofs_ikram', 'ofs_defter', 'ofs_cikar', 'ofs_kaldir', 'ofs_vaat_acikla', 'ofs_foto',
    'genel_vekalet_durum', 'genel_vekalet_ver', 'genel_vekalet_yanit', 'genel_vekalet_bitir', 'genel_vekalet_ustlen', 'genel_vekalet_dava_ac', 'il_projesi_durum', 'il_projesi_baslat', 'il_projesi_ad_kaldir',
    'yilbasi_kutu_durum', 'yilbasi_kutu_ac', 'hediye_durum', 'hediye_al', 'gk_bugun', 'toptanci_kar', 'kisi_notlarim', 'kisi_notu_yaz', 'oyuncu_arama_makam', 'gazete_yazar_sinir', 'vali_takdir_ver', 'vali_yetki_masa',
    -- 31.12.2026 Öneri paketi 4 (sql/zz_20261231_oneri_paketi_4.sql)
    'devam_paneli', 'mazeret_bildir', 'mazeret_karar', 'devam_hatirlat', 'kardes_panel', 'kardes_teklif', 'kardes_yanit', 'kardes_surdur', 'kardes_proje_ac', 'kardes_katki_ver', 'kardes_bulusma_ac', 'kardes_katil', 'kitap_itirazlarim', 'kitap_itiraz_ac', 'kitap_itiraz_islem', 'bag_ofis_panel', 'bag_ofis_ac', 'bag_ofis_bagisla', 'bag_ofis_gonullu_ol',
    -- 31.12.2026 Öneri paketi 3 (sql/zz_20261231_oneri_paketi_3.sql)
    'kurum_logo_durum', 'kurum_logo_hazirla', 'kurum_logo_gonder', 'kurum_logo_geri', 'kurum_logolari', 'mod_kurum_logo_liste', 'mod_kurum_logo_karar',
    -- 31.12.2026 Öneri paketi 2 (sql/zz_20261231_oneri_paketi_2.sql)
    'gelen_paralarim', 'gelen_para_yanit', 'pay_artis_bilgi', 'pay_artis_ac', 'pay_artis_oyla', 'dernek_yardim_durum', 'dernek_yardim_oner', 'dernek_yardim_oy', 'otobus_ihaleler', 'otobus_teklif_ver', 'tv_reyting_kazanc', 'ajans_kendi_anket', 'ajans_kendi_bilgi', 'daire_kira_panel', 'daire_ilan_ver', 'daire_kirala', 'daire_sozlesme_birak',
    'krk_kutu', 'krk_album', 'krk_album_ekle', 'krk_album_kaldir', 'krk_foto_mod_kaldir', 'krk_biyografi',
    -- 27.12.2026 Onaylı üye alımı (sql/zz_20261227_uye_alim_onay.sql)
    'parti_uye_alim', 'parti_uye_alim_ayar', 'parti_uye_basvur', 'parti_uye_basvuru_geri_al', 'parti_uye_karar',
    -- 22.12.2026 Randevu ve Ziyaret (sql/zz_20261222_gorusme.sql)
    -- (aşağıda) ve Dernek Merkezi (sql/zz_20261222_dernek_merkez.sql)
    'dernek_merkez', 'dernek_ozetim', 'dernek_yk_teklif_gonder', 'dernek_yk_teklif_yanit', 'dernek_yk_teklif_geri', 'dernek_yk_gorev_ver',
    'dernek_yayin_yaz', 'dernek_yayin_oku', 'dernek_yayin_alkis', 'dernek_yayin_kaldir', 'dernek_yayinlar', 'dernek_takip_et', 'dernek_aidat_belirle', 'dernek_aidat_ode',
    'dernek_vitrin_al', 'dernek_toplanti_ac', 'dernek_toplanti_katil', 'dernek_toplanti_iptal', 'dernek_oylama_ac', 'dernek_oylama_oy',
    'dernek_imza_ac', 'dernek_imzala', 'dernek_imza_yanit', 'dernek_imza_kaldir', 'randevu_muhataplar',
    'gorusme_muhatap', 'gorusme_ekip', 'gorusme_muhataplar', 'gorusme_iste', 'gorusme_yanit', 'gorusme_karsi_yanit', 'gorusme_iptal',
    'gorusme_ziyaret_planla', 'gorusme_hatirlat', 'gorusme_gir', 'gorusme_talep_ilet', 'gorusme_talep_destek', 'gorusme_talep_yanit', 'gorusme_beyan',
    'gorusme_detay', 'gorusme_merkez', 'gorusme_ozet', 'gorusme_ziyaretler', 'gorusme_kapali_ayarla', 'mod_gorusme_kaldir',
    -- 22.12.2026 Şirket Masası (sql/zz_20261222_sirket_masasi.sql)
    'sirket_masasi', 'sirket_kapat_onizle', 'sirket_toplu',
    -- 22.12.2026 Görev Masası + Anketler (sql/zz_20261222_makam_gorev_anket.sql)
    'kurum_anket_merkez', 'kurum_anket_ozet', 'kurum_anket_ac', 'kurum_anket_oyla', 'kurum_anket_kapat', 'baro_ym_anket_ac', 'mod_kurum_anket_kaldir',
    -- 22.12.2026 Cumhurbaşkanlığı Kriz Masası + moderatör anket denetimi (sql/zz_20261222_kriz_masasi.sql)
    'parti_toplanti_merkez', 'parti_toplanti_kur', 'parti_toplanti_bitir', -- 23.12.2026 zz_20261223_oneriler.sql
    'kriz_masasi_merkez', 'kriz_masasi_adaylar', 'kriz_masasi_kur', 'kriz_masasi_detay', 'kriz_masasi_yanit', 'kriz_masasi_gir',
    'kriz_karar_yaz', 'kriz_karar_tutum', 'kriz_masasi_uzat', 'kriz_masasi_bitir', 'kriz_masasi_iptal',
    'mod_kurum_anketler', 'mod_dernek_oylama_kaldir',
    'masa_isleri', -- 01.01.2027 (sql/zz_20270101_masa_isleri.sql)
    'makam_dosyam', 'makam_dosya_cevap', -- 25.12.2026 Masandaki Dosya (sql/zz_20261225_makam_gorevleri.sql)
    -- 22.12.2026 Yılın Enleri (sql/zz_20261222_yilin_enleri.sql) + Siyasi Pusula (sql/zz_20261222_siyasi_pusula.sql)
    'yilin_moderatoru_durum', 'yilin_moderatoru_oyla', -- 31.12.2026 (sql/zz_20261231_yilin_moderatoru.sql)
    'yilin_enleri_durum', 'yilin_enleri_detay', 'yilin_enleri_ara', 'yilin_enleri_liste', 'yilin_enleri_oner', 'yilin_enleri_oyla', 'yilin_enleri_final_oyla', 'yilin_enleri_alkisla', 'yilin_enleri_arsiv',
    'pusula_durum', 'pusula_kaydet', 'pusula_gec',
    'il_kalkinma_onizle', 'il_kalkinma_teklif', 'il_tesvik_onizle', 'il_tesvik_teklif', -- 26.12.2026 Meclis'in yeni konuları (sql/zz_20261226_meclis_yeni_kurallar.sql)
    'profil_gorevlerim', -- 26.12.2026 Görevlerim ve üyeliklerim (sql/zz_20261226_profil_gorevlerim.sql)
    -- 22.12.2026 Belediyelere bütçe aktarımı (sql/zz_20261222_belediye_yardim.sql)
    'belediye_yardim_panel', 'belediye_yardim_iste', 'belediye_yardim_geri_cek', 'belediye_yardim_karar', 'belediye_yardim_gonder',
    -- 22.12.2026 Kurum kararı + avukatlık taban ücreti (sql/zz_20261222_kurum_karar.sql)
    'kurum_karar_merkez', 'kurum_karar_ver', 'baro_taban_anket_ac', 'avukat_taban_ucret',
    'kalkan2_kapi'
  ];
-- @@rpc_yuzey_izin_son@@
  anon_izin text[] := array['surum', 'uygulama_ayar', 'kalkan2_kapi'];  -- kalkan2_kapi: giriş öncesi isteklerde de çalışır
  r record;
begin
  for r in
    select p.oid::regprocedure as imza, p.proname as ad, n.nspname as sema
    from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname in ('public', 'oyun')
      and p.prokind in ('f', 'p', 'a')
  loop
    begin
      if r.sema = 'public' and r.ad = any (izin) then
        execute format('revoke all on function %s from public, anon', r.imza);
        execute format('grant execute on function %s to authenticated', r.imza);
        if r.ad = any (anon_izin) then
          execute format('grant execute on function %s to anon', r.imza);
        end if;
      else
        execute format('revoke all on function %s from public, anon, authenticated', r.imza);
      end if;
      if exists (select 1 from pg_roles where rolname = 'service_role') then
        execute format('grant execute on function %s to service_role', r.imza);
      end if;
    exception when others then
      raise warning 'izin atlandı (%): %', r.imza, sqlerrm;
    end;
  end loop;
end
$izin$;

-- Paralel PR'ler bu dalda yok. Kilit en sonda çalışınca onların grant'ını ezmesin.
-- Fonksiyon henüz yoksa atlanır; varsa doğru rol açık kalır.
do $paralel$
begin
  -- PR #38: Realtime satırını kim görür. RLS koşulu, oyun RPC'si değil.
  -- Yazan oyun.canli_sinyal(text) ve tetikleyici istemciye kapalı kalır.
  if to_regprocedure('oyun.canli_sinyal_gorur(text)') is not null then
    revoke all on function oyun.canli_sinyal_gorur(text) from public, anon;
    grant execute on function oyun.canli_sinyal_gorur(text) to authenticated;
  end if;
  if to_regprocedure('oyun.canli_sinyal(text)') is not null then
    revoke all on function oyun.canli_sinyal(text) from public, anon, authenticated;
  end if;
  if to_regprocedure('oyun.canli_sinyal_tetik()') is not null then
    revoke all on function oyun.canli_sinyal_tetik() from public, anon, authenticated;
  end if;
  -- PR #40: ödül hazırlığı oyuncuya, SSV tahsilatı yalnız service_role.
  if to_regprocedure('public.reklam_ssv_isle(jsonb)') is not null then
    revoke all on function public.reklam_ssv_isle(jsonb) from public, anon, authenticated;
    if exists (select 1 from pg_roles where rolname = 'service_role') then
      grant execute on function public.reklam_ssv_isle(jsonb) to service_role;
    end if;
  end if;
end
$paralel$;
