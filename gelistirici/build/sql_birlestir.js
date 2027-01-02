// Windows/Linux: yalnızca dosya üretir, veritabanına bağlanmaz.
const fs = require('fs'), path = require('path');
const kok = path.join(__dirname, '..');
const oku = ad => fs.readFileSync(path.join(kok, 'sql', ad), 'utf8').replace(/\r\n/g, '\n').trimEnd();
// Canlıda Supabase migration'larıyla kurulmuş tablolara (halk hareketleri, gözaltı, kabine süresi, görev denetimi) dayanan
// modüller: tam kurulumda bu tablolar yoksa dosya atlanır, varsa tek parça çalışır. Böylece tam kurulum bozulmaz.
const KOSULLU = {
  // 17.12.2026: vali yardımcısı yetki devri; canlıda migration'la kurulmuş makam yardımcılığı, valilik yetkileri ve duyuru/takdir işlevlerine dayanır.
  'zz_20261217_yargi_tarafsizlik.sql': ['oyun.mahkeme_uye', 'oyun.sokak_eylem_destek', 'oyun.sokak_cagri_imza'],
  'zz_20261217_ym_sorusturma.sql': ['oyun.mahkeme_uye', 'oyun.makamlar', 'bakim.fonksiyon_yedek'],
  'zz_20261217_sokak_dinlenme.sql': ['oyun.sokak_eylem', 'oyun.sokak_cagri', 'oyun.sokak_eylem_ayar', 'bakim.fonksiyon_yedek'],
  'zz_20261217_kur_eylem_etkisi.sql': ['oyun.kur_motor', 'oyun.sokak_eylem', 'oyun.ajans_haberleri'],
  'zz_20261217_vali_ikamet.sql': ['oyun.icisleri_atama', 'oyun.parti_teskilat_gorev'],
  // 20.12.2026: bakan yardımcısı yetki devri; valideki makam yardımcılığı ve bakanlık masası işlevlerine dayanır.
  'zz_20261220_bakan_yrd_yetki_devri.sql': ['oyun.makam_yardimci', 'oyun.resmi_program_tur', 'oyun.bakanlik_aciklama', 'oyun.bakanlik_ziyaret', 'oyun.bakanlik_etkinlik'],
  'zz_20261217_vali_yrd_yetki_devri.sql': ['oyun.makam_yardimci', 'oyun.vyt_yasak', 'oyun.vali_duyuru', 'oyun.vali_takdir', 'oyun.resmi_program_tur'],
  // 16.12.2026: MASAK denetçi puanlaması ve Moderasyon Merkezi yenileme; canlıda migration'la kurulmuş MASAK/moderasyon tablo ve işlevlerine dayanır.
  'zz_20261217_kursu_parti_yetki.sql': ['oyun.parti_yetki_katalog', 'oyun.parti_sozcu', 'oyun.parti_gby_yetki', 'oyun.akis'],
  'zz_20261216_sokak_kurum_taraf.sql': ['oyun.sokak_eylem', 'oyun.sokak_eylem_destek', 'oyun.sokak_soz', 'oyun.dernekler'],
  'zz_20261216_sokak_saha_muzakere.sql': ['oyun.sokak_eylem', 'oyun.sokak_gorevli', 'oyun.sokak_aciklama', 'oyun.sokak_soz', 'oyun.sokak_cagri', 'oyun.icisleri_atama', 'oyun.dernekler'],
  'zz_20261216_masak_denetci.sql': ['oyun.masak', 'oyun.masak_gecmis', 'oyun.serbest_bagis_kayit', 'oyun.banka_transfer', 'oyun.davet'],
  // 21.12.2026: ad / kullanıcı adı reddi; canlıda migration'la kurulmuş kayıt onayı, yasaklı isim ve ad geçmişi tablolarına dayanır.
  // 21.12.2026: parti logosu; Storage, moderatör ve zamanlayıcı tablolarına dayanır.
  'zz_20261221_parti_logo.sql': ['oyun.moderatorler', 'oyun.zamanlayici_adim'],
  'zz_20261221_parti_sosyal.sql': ['oyun.moderatorler', 'oyun.parti_logo'],
  'zz_20261221_kurum_sosyal.sql': ['oyun.parti_sosyal', 'oyun.icisleri_atama', 'oyun.oda', 'oyun.baro', 'oyun.dernekler', 'oyun.sendika', 'oyun.oyuncu_gazeteleri', 'oyun.tv_kanal', 'oyun.mahkeme_uye', 'oyun.bakanliklar'],
  'zz_20261221_ad_kad_red_duzelt.sql': ['oyun_yonetim.kayit_basvurulari', 'oyun_yonetim.kayit_karar_log', 'oyun_yonetim.yasak_isim', 'oyun.moderatorler', 'oyun.kad_gecmis', 'oyun.ad_soyad_gecmis', 'oyun.magaza_jeton'],
  'zz_20261216_mod_merkezi_yenileme.sql': ['oyun.mod_kurum_durdurma', 'oyun.pano_sikayet', 'oyun.akis_sikayet', 'oyun.sohbet_grup', 'oyun.tv_program'],
  // 22.12.2026: "ekip çevrimiçi" listesi; canlıda migration'la kurulmuş moderatör tablosuna ve mod_merkez işlevine dayanır.
  'zz_20261222_mod_ekip_cevrimici.sql': ['oyun.moderatorler', 'oyun.mod_kayit'],
  // 22.12.2026: Genel Başkanlık Makamı (yalnız okur) ve GBY aday yetkisi; canlıda migration'la kurulmuş GBY yetki, il başkanlığı, disiplin kurulu ve aktif gün tablolarına dayanır.
  'zz_20261222_genel_baskanlik_makami.sql': ['oyun.parti_gby_yetki', 'oyun.il_baskanlik', 'oyun.il_baskanlik_ayar', 'oyun.pdk_dosya', 'oyun.pdk_uye', 'oyun.oyuncu_aktif_gun', 'oyun.parti_gecis', 'oyun.parti_sozcu', 'oyun.mv_parti_basvuru', 'oyun.parti_logo', 'oyun.parti_sosyal', 'oyun.kursu_takip'],
  // 27.12.2026: onaylı üye alımı; canlıda migration'la kurulmuş GBY yetki, disiplin ve makam işlevlerine dayanır.
  'zz_20261231_magaza_yeni_gelenler.sql': ['oyun.krk', 'oyun.krk_giyim', 'oyun.parti_gecis', 'oyun.parti_gecmis_temizlik', 'oyun.uygulama_ayar'],
  'zz_20261227_gorunum_ve_parti_gecmisi.sql': ['oyun.krk', 'oyun.magaza_jeton', 'oyun.paketler', 'oyun.parti_gecis', 'oyun.parti_gorev_gecmis', 'oyun.moderatorler', 'oyun.aday_teklif', 'oyun.bel_aday_teklif', 'oyun.kalkan2_yanit'],
  'zz_20261227_uye_alim_onay.sql': ['oyun.parti_yetki_katalog', 'oyun.parti_gby_yetki', 'oyun.mv_parti_basvuru', 'oyun.pdk_dosya', 'oyun.oyuncu_aktif_gun', 'oyun.zamanlayici_adim'],
  'zz_20261222_gby_aday_yetkisi.sql': ['oyun.parti_yetki_katalog', 'oyun.parti_gby_yetki', 'oyun.parti_aday_yontem'],
  // 22.12.2026: gizli baş moderatör; canlıda migration'la kurulmuş moderatör tablosuna ve mod_merkez / yk_oyuncu / basmod_talimat işlevlerine dayanır.
  'zz_20261222_mod_bas_gizli.sql': ['oyun.moderatorler', 'oyun.mod_kayit'],
  'zz_20261222_mod_bas_gizli_2.sql': ['oyun.moderatorler', 'oyun.mod_kayit'],
  // 22.12.2026: otomatik sohbet mesajı imzası; canlıda kurulmuş sohbet, karşılama ve anket işlevlerini yamalar.
  'zz_20261222_otomatik_mesaj_imza.sql': ['oyun.moderatorler', 'oyun.mod_kayit', 'oyun.genel_anket', 'oyun.sohbet_sabit'],
  // 22.12.2026: Randevu ve Ziyaret; canlıda migration'la kurulmuş tablolara (valilik ataması, oda, işçi sendikası, şirket ortaklığı, dükkânlar…) dayanır.
  'zz_20261222_gorusme.sql': ['oyun.icisleri_atama', 'oyun.oda', 'oyun.oda_uye', 'oyun.baro', 'oyun.isen', 'oyun.isen_uye', 'oyun.sendika', 'oyun.sirket_ortaklari', 'oyun.sirket_il_subeleri', 'oyun.eko_isletmeler', 'oyun.meslek_dukkan', 'oyun.sn_isletme', 'oyun.makam_yardimci', 'oyun.parti_sozcu', 'oyun.ozel_mesaj_kapali', 'oyun.kidem_kaynak', 'oyun.zamanlayici_adim', 'oyun.ajans_haberleri'],
  // 22.12.2026: Dernek Merkezi; canlıda kurulmuş kurum bilgisi, sohbet kapısı ve zamanlayıcıya dayanır.
  'zz_20261222_dernek_merkez.sql': ['oyun.dernek_uyeler', 'oyun.dernek_hareket', 'oyun.kurum_sosyal', 'oyun.sohbet_sabit', 'oyun.zamanlayici_adim', 'oyun.kanal_okuma'],
  'zz_20261222_dernek_merkez_onarim.sql': ['oyun.dernek_yk_gorev', 'oyun.gorusme', 'oyun.moderatorler'],
  'zz_20261222_sirket_masasi.sql': ['oyun.pazar_sirket', 'oyun.pazar_sektor', 'oyun.sirket_il_subeleri', 'oyun.sirket_merkezleri', 'oyun.sirket_konkordato', 'oyun.npc_stok', 'oyun.eko_urun_stok', 'oyun.eko_isletmeler', 'oyun.eko_arsalar', 'oyun.eko_yapilar', 'oyun.eko_bolumler', 'oyun.eko_projeler', 'oyun.yatirim_kredisi', 'oyun.genel_kurul', 'oyun.genel_kurul_oy', 'oyun.istihdam', 'oyun.meslek_dukkan', 'oyun.ortak_cari', 'oyun.banka_mevduat', 'oyun.sirket_denge_ayar'],
  // 22.12.2026: Yılın Enleri — canlıda migration'la kurulmuş Kürsü beğenileri, oyuncu gazeteleri/TV/kitap/dernek, avukat ruhsatı, şirket ortaklığı, arena ödülü, cihaz ve önbellek tablolarına dayanır.
  'zz_20261223_destek_duzeltmeleri.sql': ['oyun.makam_yardimci', 'oyun.parti_gorev_gecmis', 'oyun.sirket_denge_durum'],
  'zz_20261202_medya_devir.sql': ['oyun.tv_kanal', 'oyun.oyuncu_gazeteleri', 'oyun.karikatur_dergi', 'oyun.ticaret_devir_kayit', 'oyun.parti_kurum_bagis_guvenlik'],
  'zz_20261223_tv_dergi_ilan.sql': ['oyun.medya_devir', 'oyun.ilanlar', 'oyun.gazete_tiraj', 'oyun.mod_kurum_kapatma', 'oyun.tv_takip', 'oyun.tv_kutu_oyun', 'oyun.karikatur_sayi'],
  'zz_20261223_gazete_ilan.sql': ['oyun.medya_devir', 'oyun.ilanlar', 'oyun.gazete_tiraj', 'oyun.mod_kurum_kapatma'],
  'zz_20261223_kutuphane.sql': ['oyun.uc_kitap', 'oyun.uc_kitap_satis', 'oyun.mod_icerik_arsiv'],
  'zz_20261223_kanun_yaniltma_onlem.sql': ['oyun.kanunlar', 'oyun.duzenleme_tanim', 'oyun.duzenlemeler', 'oyun.eko_vergi_turleri', 'oyun.kararnameler'],
  'zz_20261223_yilin_enleri_finalist_esitlik.sql': ['oyun.ye_etkinlik', 'oyun.ye_aday', 'oyun.ye_dal'],
  'zz_20261223_yilin_enleri_final.sql': ['oyun.ye_etkinlik', 'oyun.ye_aday', 'oyun.ye_dal'],
  'zz_20261223_yilin_enleri_tam_liste.sql': ['oyun.ye_dal', 'oyun.icisleri_atama', 'oyun.bakanliklar', 'oyun.kazananlar', 'oyun.il_baskanlik', 'oyun.sirket_ortaklari', 'oyun.avukat_ruhsat'],
  'zz_20261223_yilin_enleri_aday_listesi.sql': ['oyun.ye_dal', 'oyun.icisleri_atama', 'oyun.bakanliklar', 'oyun.kazananlar'],
  'zz_20261222_yilin_enleri_yeni_dallar.sql': ['oyun.ye_dal', 'oyun.genel_onbellek', 'oyun.icisleri_atama', 'oyun.il_baskanlik', 'oyun.sirket_ortaklari'],
  'zz_20261222_yilin_enleri.sql': ['oyun.akis', 'oyun.akis_begeni', 'oyun.oyuncu_gazeteleri', 'oyun.tv_kanal', 'oyun.uc_kitap', 'oyun.dernekler', 'oyun.avukat_ruhsat', 'oyun.sirket_ortaklari', 'oyun.sirketler', 'oyun.arena_odul', 'oyun.oturumlar', 'oyun.hesap_onay', 'oyun.genel_onbellek', 'oyun.zamanlayici_adim', 'oyun.kazananlar'],
  'zz_20261222_belediye_yardim_tum.sql': ['oyun.belediye_yardim'],
  'zz_20261222_belediye_yardim.sql': ['oyun.makam_yardimci', 'oyun.zamanlayici_adim', 'oyun.bakanlik_kasa', 'oyun.belediye_sehir_hareket'],
  'zz_20261222_siyasi_pusula.sql': ['oyun.parti_kimlik'],
  'zz_20261223_pusula_millet_ekseni.sql': ['oyun.pusula', 'oyun.pusula_ideoloji'],
  'zz_20261222_gorusme_kanal.sql': ['oyun.gorusme', 'oyun.sohbet_grup', 'oyun.resmi_kabul_davetleri', 'oyun.makam_yardimci', 'oyun.moderatorler'],
  // 22.12.2026: Makam görevleri + kurum anketi; canlıda migration'la kurulmuş makam ajandası eklerine, il başkanlığı, GBY yetki, oda, baro, dünya masası, mahkeme ve dernek oylaması tablolarına dayanır.
  'zz_20261222_anket_sonuc_gorunurluk.sql': ['oyun.kurum_anket', 'oyun.dernek_oylama', 'oyun.il_baskanlik'],
  'zz_20261223_oneriler.sql': ['oyun.gorusme', 'oyun.gorusme_katilimci', 'oyun.kriz_cagri', 'oyun.il_baskanlik', 'oyun.icisleri_atama', 'oyun.eko_bolumler', 'oyun.eko_yapilar', 'oyun.sirket_kasa_kaynak', 'oyun.adliye_davalar', 'oyun.zamanlayici_adim'],
  'zz_20261222_kriz_masasi.sql': ['oyun.gorusme', 'oyun.gorusme_katilimci', 'oyun.kurum_anket', 'oyun.icisleri_atama', 'oyun.dunya_ulke', 'oyun.zamanlayici_adim'],
  'zz_20261222_kurum_karar.sql': ['oyun.kurum_anket', 'oyun.dernek_oylama', 'oyun.avukat_teklifleri', 'oyun.avukat_pazarlik', 'oyun.hukuk_is_teklifleri', 'oyun.il_baskanlik', 'oyun.zamanlayici_adim'],
  'zz_20261222_makam_gorev_anket.sql': ['oyun.resmi_kabul_davetleri', 'oyun.makam_yardimci', 'oyun.il_baskanlik', 'oyun.parti_gby_yetki', 'oyun.parti_yetki_katalog', 'oyun.oda', 'oyun.oda_hareket', 'oyun.baro', 'oyun.baro_uyeleri', 'oyun.baro_mahkeme_sure', 'oyun.dunya_ulke', 'oyun.dunya_haber', 'oyun.mahkeme_uye', 'oyun.mahkeme_aday_riza', 'oyun.dernek_oylama', 'oyun.dernek_yk_gorev', 'oyun.kidem_kaynak', 'oyun.zamanlayici_adim', 'bakim.fonksiyon_yedek'],
  // 16.12.2026: Kıdem cezaları; canlıda migration'la kurulmuş disiplin/ceza tablolarına tetikleyici bağlar.
  'zz_20261216_kidem_dusus.sql': ['oyun.mod_kisit', 'oyun.adliye_davalar', 'oyun.masak', 'oyun.gk_disiplin', 'oyun.pdk_dosya', 'oyun.krediler'],
  // 11.12.2026: Yük kalkanı 2; canlıda migration'la kurulmuş yük nabzına (yuk_durum/yuk_gecmis) ve ilk kalkana (kalkan_yanit) dayanır.
  'zz_20261211_kalkan2_altyapi.sql': ['oyun.yuk_durum', 'oyun.yuk_gecmis', 'oyun.kalkan_yanit', 'oyun.secimler'],
  // 10.12.2026: Aktiflik paketi; Genel Kurul, zamanlayıcı, sendika/istihdam/yarışma ayarları, il teşkilatı ve push tablolarına dayanır.
  'zz_20261210_pasif_oyuncu.sql': ['oyun.gk_birlesim', 'oyun.gk_oylama', 'oyun.gk_gundem', 'oyun.gk_salonda', 'oyun.gk_oy', 'oyun.meclis_yoklama', 'oyun.zamanlayici_adim', 'oyun.sy_ayar', 'oyun.isen_ayar', 'oyun.kg_ayar', 'oyun.parti_teskilat_gorev', 'oyun.parti_gby', 'oyun.cihazlar', 'oyun.push_kuyruk', 'oyun.gb_mv_cb_iptal_arsivi', 'oyun.cb_kararlar', 'oyun.parti_aday_tanitim'],
  // 30.11.2026: Hukuk büroları; canlı migration'larla gelen baro adli yardım, istinaf, zamanlayıcı, portal ayar kataloğu, GBY yetki ve oturum tablolarına dayanır.
  'zz_20261130_hukuk_burolari.sql': ['oyun.hukuk_burolari', 'oyun.hukuk_buro_uyeleri', 'oyun.avukat_vekaletleri', 'oyun.baro_adli_yardim', 'oyun.baro', 'oyun.adliye_istinaf', 'oyun.zamanlayici_adim', 'oyun.yp_ayar_katalog', 'oyun.sirket_kasa_kaynak', 'oyun.parti_gby_yetki', 'oyun.oturumlar', 'oyun.baro_disiplin'],
  // 27.11: İl Başkanlığı Masası; canlı migration'larla gelen il teşkilatı, GBY yetki, miting, stant, akış, kıdem ve zamanlayıcı tablolarına dayanır.
  'zz_20261127_il_baskanligi_masasi.sql': ['oyun.il_baskanlik', 'oyun.il_kongre', 'oyun.il_yonetim_kurulu', 'oyun.parti_teskilat_gorev', 'oyun.parti_gby_yetki', 'oyun.mitingler', 'oyun.stant', 'oyun.akis', 'oyun.kidem_kaynak', 'oyun.zamanlayici_adim', 'oyun.ajans_haberleri', 'oyun.oturumlar'],
  'zz_20261126_pdk_otomatik_ac.sql': ['oyun.pdk_dosya', 'oyun.ayarlar'],
  'zz_20261201_pdk_hizli_atama.sql': ['oyun.pdk_uye', 'oyun.pdk_dosya'],
  'zz_20261201_meclis_baskanlik_anma.sql': ['oyun.gk_birlesim', 'oyun.gk_ayar', 'oyun.gk_tutanak', 'oyun.akis_sikayet', 'oyun.sohbet_grup', 'oyun.ittifaklar'],
  // 26.11: MYK + Disiplin Kurulu; canlı migration'larla gelen imza kampanyası, moderatör ve Yüksek Mahkeme tablolarına dayanır.
  'zz_20261126_parti_disiplin_kurulu.sql': ['oyun.sos_parti_imza', 'oyun.sos_parti_imzaci', 'oyun.moderatorler', 'oyun.mahkeme_uye', 'oyun.parti_gby', 'oyun.parti_teskilat_gorev', 'oyun.mesajlar'],
  'zz_20261116_baro_mudafi_guvence.sql': ['oyun.gozalti_baro_talep', 'oyun.sokak_baro_talep', 'oyun.yonetim_tutuklama', 'oyun.icisleri_tedbir_v2', 'oyun.baro_adli_yardim', 'oyun.zamanlayici_adim'],
  'zz_20261116_kabine_48_saat_kaldir.sql': ['oyun.cb_kabine_sure'],
  'zz_20261116_makam_guvenligi.sql': ['oyun_yonetim.gorev_denetim', 'oyun.gorev_tercihi', 'oyun.cb_yardimcisi_teklifleri', 'oyun.mahkeme_uye'],
  'zz_20261116_gby_yetki_sistemi.sql': ['oyun.parti_gby', 'oyun.parti_teskilat_gorev', 'oyun.partiler'],
  'zz_20261116_yk_kurum_gorevleri.sql': ['oyun.mahkeme_uye', 'oyun.icisleri_atama', 'oyun.vali_havuz', 'oyun.oda', 'oyun.baro'],
  'zz_20261116_il_kongre_sistemi.sql': ['oyun.parti_gby', 'oyun.parti_teskilat_gorev', 'oyun.parti_teskilat', 'oyun.iller'],
  'zz_20261116_kredi_denge.sql': ['oyun.krediler', 'oyun.oyb_kredi', 'oyun.kredi_kartlari', 'oyun.masak', 'oyun.yatirim_kredisi'],
  'zz_20261116_davet_aktiflik.sql': ['oyun.davet', 'oyun.davet_ayar', 'oyun.oturumlar', 'oyun.masak', 'oyun.zamanlayici_adim'],
  'zz_20261116_mod_gorev_finans.sql': ['oyun.moderatorler', 'oyun.masak', 'oyun.yatirim_kredisi', 'oyun.davet_aktiflik_odul'],
  'zz_20261116_kurucu_partiler.sql': ['oyun.secim_takvim_istisna', 'oyun.zamanlayici_adim', 'oyun.parti_teskilat'],
  'zz_20261117_ad_soyad_profil.sql': ['oyun_yonetim.yasak_isim', 'oyun.moderatorler'],
  'zz_20261118_moderasyon_merkezi.sql': ['oyun.moderatorler', 'oyun.masak', 'oyun.destek_talep', 'oyun_yonetim.kayit_basvurulari', 'oyun.hesap_onay', 'oyun.oturumlar'],
  'zz_20261118_bildirim_imza.sql': ['oyun.moderatorler', 'oyun.destek_talep', 'oyun.yayinlar'],
  'zz_20261118_ifade_cagri.sql': ['oyun.yonetim_tutuklama', 'oyun.tarife', 'oyun.zamanlayici_adim', 'oyun.sokak_gozalti', 'oyun.icisleri_tedbir_v2'],
  'zz_20261118_sohbet_denetim_bakanlik_dava.sql': ['oyun.moderatorler', 'oyun.adliye_davalar', 'oyun.bakanlik_kasa', 'oyun.sokak_eylem', 'oyun.sohbet_grup', 'oyun.ittifaklar', 'oyun.mahkeme_ayar'],
  'zz_20261118_mod_gizlilik.sql': ['oyun.moderatorler', 'oyun.mesajlar', 'oyun.ozel', 'oyun.yayinlar', 'oyun.adliye_davalar', 'oyun.masak'],
  // 19.11: bugünkü canlı moderasyon migration'larına (3 masa, inceleme kısıtı) dayanır; onlar yoksa atlanır.
  'zz_20261119_mod_cikar_yon.sql': ['oyun.moderatorler', 'oyun.mod_talep', 'oyun.mod_nobet_durum', 'oyun.masak', 'oyun.akis_sikayet', 'oyun.adliye_davalar'],
  'zz_20261116_kayit_onay_ad_soyad.sql': ['oyun_yonetim.kayit_basvurulari', 'oyun.moderatorler', 'oyun.yonetici_kimlik'],
  // 20.11: masa yetkileri / Yönetime Yaz canlı migration'larının (oyun.mod_kisit, oyun.destek_mesaj) üstüne kurulur; kaynakları depoda olmadığı için onlar yoksa atlanır.
  'zz_20261120_duyuru_sinir_imza.sql': ['oyun.moderatorler', 'oyun.yayinlar', 'oyun.mod_kisit', 'oyun.yonetim_tutuklama'],
  'zz_20261120_istinaf_dairesi.sql': ['oyun.moderatorler', 'oyun.adliye_istinaf', 'oyun.adliye_juri', 'oyun.juri_ihmal', 'oyun.mod_kisit', 'oyun.mod_kayit'],
  'zz_20261120_istinaf_kura.sql': ['oyun.moderatorler', 'oyun.adliye_istinaf', 'oyun.adliye_juri', 'oyun.juri_ihmal', 'oyun.mod_kisit', 'oyun.mod_kayit'],
  'zz_20261120_istinaf_teminat.sql': ['oyun.moderatorler', 'oyun.adliye_istinaf', 'oyun.adliye_juri', 'oyun.bakanlik_kasa', 'oyun.mod_kisit', 'oyun.hesap_hareket'],
  'zz_20261120_yardim_masasi.sql': ['oyun.moderatorler', 'oyun.mesajlar', 'oyun.kanal_okuma', 'oyun.destek_mesaj', 'oyun.mod_kisit', 'oyun.sohbet_grup'],
  // 20.11: sohbete yönetim adına yazma; Yardım Masası'nın (mesajlar.gorevli) ve masa yetkilerinin üstüne kurulur.
  'zz_20261120_yonetim_sohbet.sql': ['oyun.moderatorler', 'oyun.mesajlar', 'oyun.mod_kisit', 'oyun.destek_mesaj', 'oyun.sohbet_grup', 'oyun.ittifaklar', 'oyun.mod_kayit'],
  // 21.11: bakanlık teklifi takılması + benzer kayıtlar, Meclis üye tamsayısı, Cumhurbaşkanına vekâlet, CB dönem sınırı, nöbetçi hâkimlik.
  // Canlı migration'larla kurulmuş tablolara dayanır; yama yardımcısı oyun._yama ilk dosyadadır (sıra korunmalı).
  'zz_20261121_teklif_bakim.sql': ['oyun.bakan_teklifleri', 'oyun.tcmb_teklifleri', 'oyun.hukumetler', 'oyun.oyb_kredi_teklifi', 'oyun.kamu_kurum_atama', 'oyun.icisleri_anlasma_v2', 'oyun.borsa_emir', 'oyun.zamanlayici_adim'],
  'zz_20261121_meclis_tamsayi.sql': ['oyun.kazananlar', 'oyun.bakan_teklifleri', 'oyun.zamanlayici_adim'],
  'zz_20261121_cb_vekalet.sql': ['oyun.cb_yardimcisi_teklifleri', 'oyun_yonetim.gorev_denetim', 'oyun.bakan_teklifleri', 'oyun.zamanlayici_adim'],
  'zz_20261121_cb_donem_siniri.sql': ['oyun.cb_bagimsiz_kampanya', 'oyun.bakan_teklifleri', 'oyun.zamanlayici_adim'],
  'zz_20261121_mod_sohbet_sekme.sql': ['oyun.moderatorler', 'oyun.mod_kisit'],
  // 22.11: resmî uyarı, para cezası, kademeli susturma, saatlik uzaklaştırma (mod_kisit canlı migration'la kuruldu).
  'zz_20261122_kucuk_cezalar.sql': ['oyun.moderatorler', 'oyun.mod_kisit', 'oyun.hazine_kalem'],
  // 23.11: Kullanıcı Sözleşmesi; kayıt başvuru tablosu (16.11 canlı migration) yoksa atlanır.
  'zz_20261123_kullanici_sozlesmesi.sql': ['oyun_yonetim.kayit_basvurulari'],
  'zz_20261121_nobetci_hakimlik.sql': ['oyun.yonetim_tutuklama', 'oyun.tarife', 'oyun.zamanlayici_adim', 'oyun.mahkeme_uye', 'oyun.adliye_davalar', 'oyun.mahkeme_ayar'],
  // 23.11: Cihaz yasağı; kayıt başvuru tablosu, oturum kaydı, çoklu hesap onayı ve moderatör tabloları (canlı migration'lar) yoksa atlanır.
  // 23.11: yönetimden oyuncuya özel mesaj / yazılı uyarı; Yönetime Yaz tabloları (20.11 canlı migration) yoksa atlanır.
  'zz_20261123_mod_oyuncuya_yaz.sql': ['oyun.destek_talep', 'oyun.destek_mesaj', 'oyun.moderatorler', 'oyun.mod_kayit'],
  'zz_20261123_cihaz_yasak.sql': ['oyun_yonetim.kayit_basvurulari', 'oyun.oturumlar', 'oyun.hesap_onay', 'oyun.moderatorler', 'oyun.mod_kayit', 'oyun.yonetici_kimlik'],
  // 24.11: alıntılı yanıt; sohbet_oku'nun Yardım Masası / yönetim adına yazma (20.11 canlı migration'ları) üstündeki hâlini yazar, onlar yoksa atlanır.
  'zz_20261124_mesaj_alinti.sql': ['oyun.moderatorler', 'oyun.mesajlar', 'oyun.ozel', 'oyun.mod_kisit', 'oyun.destek_mesaj', 'oyun.sohbet_grup', 'oyun.kanal_okuma'],
  // 24.11: Kürsü denetimi + paylaşım aralığı + herkese açık Talep kutusu; Kürsü şikâyet ve Yönetime Yaz tabloları (canlı migration'lar) yoksa atlanır.
  'zz_20261124_kursu_denetim_talep.sql': ['oyun.akis', 'oyun.akis_sikayet', 'oyun.moderatorler', 'oyun.destek_talep', 'oyun.destek_mesaj', 'oyun.mod_kayit', 'oyun.mod_kisit'],
  // 25.11: yük hızlandırma; Kürsü (yeniden paylaşım, takip, beğenmeme), alıntılı sohbet ve İçişleri atama tabloları (bir kısmı canlı migration) yoksa atlanır.
  'zz_20261126_kurultay_imza_devir.sql': ['oyun.sos_parti_imza', 'oyun.sos_parti_imzaci', 'oyun.ticaret_devir_kayit', 'oyun.sirket_devir_vergi', 'oyun.icra_haciz_yeni', 'oyun.oyb_icra_haciz', 'oyun.sirket_konkordato', 'oyun.eko_vergi_hareket', 'oyun_yonetim.parti_kurultay_kilit'],
  'zz_20261126_destek_atama.sql': ['oyun.destek_talep', 'oyun.destek_mesaj', 'oyun.moderatorler', 'oyun.mesajlar', 'oyun.kanal_okuma', 'oyun.sohbet_grup_uye', 'oyun.parti_gby', 'oyun.parti_teskilat_gorev'],
  'zz_20261126_kitap_takip.sql': ['oyun.uc_kitap', 'oyun.uc_kitap_satis', 'oyun.sirket_ortaklari', 'oyun.akilli_bildirim'],
  'zz_20261125_yuk_hizlandirma.sql': ['oyun.akis', 'oyun.akis_begenmeme', 'oyun.akis_etiket', 'oyun.kursu_yp', 'oyun.kursu_takip', 'oyun.mesajlar', 'oyun.kanal_okuma', 'oyun.icisleri_atama', 'oyun.parti_gby', 'oyun.oda', 'oyun.dernekler'],
  // 25.11: Şirket Kazanç Dengesi; şube, mağaza satışı, zamanlayıcı adımı ve portal ayarı tabloları (bir kısmı canlı migration) yoksa atlanır.
  'zz_20261125_sirket_kazanc_dengesi.sql': ['oyun.pazar_sirket', 'oyun.pazar_sektor', 'oyun.pazar_ayar', 'oyun.sirket_il_subeleri', 'oyun.eko_npc_satis', 'oyun.eko_isletmeler', 'oyun.zamanlayici_adim', 'oyun.yp_ayar_katalog', 'oyun.satin_almalar'],
  // 26.11: Kademeli Getiri + İstihdam; kazanç dengesi, mağaza, ek iş ve oturum tabloları (bir kısmı canlı migration) yoksa atlanır.
  // 27.11: Mağaza Paketi 2; mağaza, kürsü, seçim ve parti tabloları (bir kısmı canlı migration) yoksa atlanır.
  'zz_20261127_magaza_paket2.sql': ['oyun.paketler', 'oyun.magaza_jeton', 'oyun.magaza_hesap', 'oyun.oyuncu_hak', 'oyun.akis', 'oyun.engellemeler', 'oyun.kazananlar', 'oyun.oylar', 'oyun.mesajlar', 'oyun.parti_gby', 'oyun.parti_sozcu', 'oyun.moderatorler', 'oyun.satin_almalar'],
  'zz_20261129_isci_sendikalari.sql': ['oyun.istihdam', 'oyun.istihdam_mesai', 'oyun.kg_ayar', 'oyun.oda', 'oyun.oda_uye', 'oyun.kidem_kaynak', 'oyun.makamlar'],
  'zz_20261129_gm_destek_gorunurluk.sql': ['oyun.m2_gm_katki', 'oyun.m2_destek', 'oyun.m2_ayar', 'oyun.olaylar', 'oyun.mesajlar'],
  'zz_20261127_genel_merkez.sql': ['oyun.m2_ayar', 'oyun.m2_gm_katki', 'oyun.paketler', 'oyun.parti_teskilat', 'oyun.il_baskanlik', 'oyun.parti_gby'],
  // 28.11: MASAK Finans Masası + kapsam; aktarım, moderasyon ve banka tabloları (bir kısmı canlı migration) yoksa atlanır.
  'zz_20261128_masak_finans_masasi.sql': ['oyun.masak', 'oyun.guvenlik_ayar', 'oyun.banka_transfer', 'oyun.serbest_bagis_kayit', 'oyun.ib_hareket', 'oyun.moderatorler', 'oyun.mod_kisit', 'oyun.banka_musteri', 'oyun.krediler', 'oyun.oyb_kredi', 'oyun.ib_vadesiz', 'oyun.sirketler'],
  'zz_20261128_masak_kapsam.sql': ['oyun.masak', 'oyun.guvenlik_ayar', 'oyun.banka_transfer', 'oyun.serbest_bagis_kayit', 'oyun.ib_hareket', 'oyun.moderatorler', 'oyun.mod_kisit', 'oyun.banka_musteri', 'oyun.krediler', 'oyun.oyb_kredi', 'oyun.ib_vadesiz', 'oyun.sirketler'],
  'zz_20261128_parti_duyuru.sql': ['oyun.mesajlar', 'oyun.partiler', 'oyun.parti_gby', 'oyun.parti_sozcu', 'oyun.bildirimler', 'oyun.sohbet_grup', 'oyun.kanal_okuma'],
  'zz_20261128_masak_duzen.sql': ['oyun.masak', 'oyun.guvenlik_ayar', 'oyun.banka_transfer', 'oyun.serbest_bagis_kayit', 'oyun.ib_hareket', 'oyun.moderatorler', 'oyun.mod_kisit', 'oyun.banka_musteri', 'oyun.krediler', 'oyun.oyb_kredi', 'oyun.ib_vadesiz', 'oyun.sirketler'],
  'zz_20261202_masak_inceleme.sql': ['oyun.masak', 'oyun.guvenlik_ayar', 'oyun.banka_transfer', 'oyun.serbest_bagis_kayit', 'oyun.ib_hareket', 'oyun.moderatorler', 'oyun.mod_kisit', 'oyun.banka_musteri', 'oyun.krediler', 'oyun.oyb_kredi', 'oyun.ib_vadesiz', 'oyun.sirketler', 'oyun.hesap_hareket', 'oyun.banka_hareket', 'oyun.ticaret_devir_kayit', 'oyun.masak_gecmis'],
  'zz_20261126_kademeli_getiri_istihdam.sql': ['oyun.sirket_denge_ayar', 'oyun.sirket_denge_durum', 'oyun.pazar_sirket', 'oyun.ek_is_katalog', 'oyun.ek_is_kayit', 'oyun.kidem_kaynak', 'oyun.magaza_hesap', 'oyun.magaza_jeton', 'oyun.paketler', 'oyun.oturumlar'],
  // 27.11: Genel Kurul salonu; Meclis tamsayısı, ad-soyad, Yardım Masası (mesajlar.gorevli) ve kıdem tabloları (canlı migration'lar) yoksa atlanır.
  'zz_20261127_tbmm_genel_kurul.sql': ['oyun.meclis_soz', 'oyun.mesajlar', 'oyun.kazananlar', 'oyun.bakan_teklifleri', 'oyun.zamanlayici_adim', 'oyun_yonetim.yasak_isim', 'oyun.moderatorler', 'oyun.destek_mesaj', 'oyun.mod_kisit', 'oyun.kidem_kaynak'],
  // 27.11: komisyon ve Meclis araştırması tabloları canlı migration'la (14.10 siyasi kurumlar) kuruldu; onlar ya da Genel Kurul yoksa atlanır.
  'zz_20261127_tbmm_denetim_vekil.sql': ['oyun.kom_tanim', 'oyun.kom_uye', 'oyun.kom_kanun', 'oyun.kom_oy', 'oyun.meclis_arastirma', 'oyun.gk_birlesim', 'oyun.bakan_soru', 'oyun.kidem_kaynak'],
};
const okuKosullu = ad => {
  const govde = oku(ad), tablolar = KOSULLU[ad];
  if (!tablolar) return govde;
  if (govde.includes('$kosullu_govde$')) throw new Error(ad + ': koşullu gövde etiketi çakışıyor');
  const kosul = tablolar.map(t => `to_regclass('${t}') is null`).join(' or ');
  return `-- ${ad} (koşullu)\ndo $kosullu_dis$\nbegin\n  if ${kosul} then raise notice '${ad} atlandı: önkoşul tablo yok'; return; end if;\n  execute $kosullu_govde$\n${govde}\n$kosullu_govde$;\nend $kosullu_dis$;`;
};
const surum = fs.readFileSync(path.join(kok, 'SURUM'), 'utf8').trim();
if (!/^\d{4}\.\d{2}\.\d{2}-\d+$/.test(surum)) throw new Error('Geçersiz sürüm');
const dosyalar = ['01_sema.sql', 'iller.sql', '02_motor.sql', '03_api.sql', '05_kabine_sosyal.sql', '07_devlet.sql', '08_asama3.sql', '09_vatandas.sql', '10_ekonomi2.sql', '11_bos_makam.sql', '12_mevzuat.sql', '13_meclis.sql', '14_guvenlik.sql', '15_ekonomi3.sql', '16_moderator.sql', '17_basin_teskilat.sql', '18_ara_secim_istifa.sql', '19_siyaset_ekonomi4.sql', '20_siyasi_sistem.sql', '21_banka_transferleri.sql', '22_saatlik_vadeli.sql', '23_bagimsiz_adaylik.sql', '24_gayrimenkul.sql', '25_milli_piyango.sql', '26_ekonomi_yasalari.sql', '27_ekonomi_etkileri.sql', '28_sirket_banka_asgari.sql', '29_oyuncu_banka_liste.sql', '30_sirket_kira_satis_sermaye.sql', '31_piyasa_kazikazan.sql', '32_mulk_pazar.sql', '33_genel_baskan_vekil.sql', '34_maas_meclis.sql', '35_soru_anket.sql', '36_parti_toplanti_disiplin.sql', '37_gb_vekil_goreve_baslat.sql', '38_canli_20261008.sql', '39_oyuncu_deneyimi.sql', '40_portre_erkek_secenekleri.sql', '41_kurucu_ideoloji.sql', '42_ekonomi_vitrin_emlak.sql', '43_meclis_salt_cogunluk.sql', '44_il_emlak_stok_vergi.sql', '45_emlak_temizlik.sql', '46_miting_canli.sql', '47_test_baslangic.sql', '48_eyetkin_parti.sql', '49_celal_parti.sql', '50_parti_miting_bagimsiz.sql', '51_matestappen_parti.sql', '52_gby_gorev_miting_tepki.sql', '53_gby_gorev_yetki.sql', '54_ittifak_teklif_ortak_aday.sql', '55_dernekler.sql', '56_mv_test_ittifak_vitrin.sql', '57_dernek_sohbet.sql', '58_sivil_demokrasi_kurultay.sql', '59_roportaj_duello_cevap_hakki.sql', '60_imza_dilekce_katilim.sql', '61_katilim_son_duzeltmeler.sql', '62_halka_arz.sql', '62_hayat_gorevleri.sql', '63_gb_mv_cb_adaylik.sql', '63_halka_arz_kar_birikim.sql', '65_mv_bakan_uyum.sql', '06_yetkiler.sql', '68_bildirim_goster.sql', '69_adliye.sql', '70_parti_sozcu_bilgi.sql', '71_yargic_oner_secim_itiraz.sql', '72_parti_birlesme_ortak_mv_listesi.sql', '73_ortak_mv_pusula_ittifak_koruma.sql', '74_meclis_rehber.sql', '75_secim_gecesi.sql', '77_bos_makam_firsat.sql', '78_akis.sql', '79_basarim_rapor_gun_ozeti.sql', '80_erken_secim_takvim_koruma.sql', '81_cimer.sql', '82_akis_sosyal.sql', '83_yargi_reformu.sql', '84_ekonomi_pazar_ihale.sql', '85_ekonomi_borsa_rekabet.sql', '86_reklam_anket_ajansi.sql', '87_haftalik_kredi.sql', '88_ekonomi_guvenligi.sql', '89_belediye_sehir.sql', '91_belediye_detay.sql', '93_ekonomi_kurumlar.sql', '94_cevrimici_oyuncular.sql',
  '76_sonuc_mv_takma_ad_duzeltme.sql', '95_gby_makam_uyumu.sql', '97_borsa_manipulasyon_koruma.sql', '98_borsa_spk_gozetim.sql', '99_ekonomi3_a_duzeltme.sql', '99_ekonomi3_b_faaliyet.sql', '99_ekonomi3_c_piyasa.sql', '100_oyuncu_arama.sql', '101_cb_yrd_guclu.sql', '101_bakanlik_gorevleri.sql', '102_siyaset_merkezi.sql', '103_oyuncu_tasinma.sql', '104_tek_uye_genel_baskan.sql', '105_tgp_tek_ad_hakki.sql', '106_cb_erken_secim.sql', '107_erken_secim_21_ekim.sql', '108_kurucu_davet_ekleme.sql', '109_ek_is_yeni_sektorler.sql', '110_yolsuzluk_musadere.sql', '111_yolsuzluk_portfoy_hazine.sql', '112_tazminat_otomatik_icra.sql', '113_yonetici_kontrol.sql', '114_hesap_silme.sql', '115_magaza.sql', '116_kamu_icra_20261022.sql', '117_kamu_yetki_koruma.sql', '117_belediye_npc_devir_20261022.sql', '118_uzaktan_yonetim_canli_20261022.sql', '119_oyuncu_incelemesi_duzeltmeler.sql', '120_sirket_merkez_ve_sehir_serbest_subeler.sql', '121_secilen_sirket_ilinin_isletme_ruhsatina_aktarimi.sql', '122_oz_sigorta.sql', '123_ortak_sermayeli_sirketler.sql', '124_ortak_sermaye_sektor_kapsami.sql', '123_avukatlik_b_modeli.sql', '124_avukatlik_pazarlik_prim.sql', '125_avukat_istatistik_duzelt.sql', '126_adliye_kurum_davalari.sql', '127_onsecim_uyelik_kesimi.sql', '128_halka_arz_gercekci.sql', '129_bildirim_merkezi.sql', '130_baro_avukat_kontenjan.sql', '131_avukat_zorunlu_sozcu.sql', '132_parti_finans_kasasi.sql', '133_piyango_kazikazan_kaldir.sql', '134_banka_ve_kar_tercihleri.sql', '135_bankacilik_v2.sql', '136_kuyumcu_doviz.sql', '137_meslek_komisyon.sql', '138_yatirim_kasasi.sql', '139_ilan_meydani.sql', '140_muzayede.sql', '141_kursu.sql', '142_bakanlik_masasi.sql', '143_oyuncu_bildirimleri_20261027.sql', '144_sohbet_tasarim.sql', '145_banka_kapasite_cbyrd.sql', '146_makam_protokol.sql', '147_yargic_maas.sql', '148_ekonomik_denge.sql', '149_miting_bilet_avukat.sql', '150_ekonomi_bilgilendirme.sql', '151_uzun_soluklu_ekonomi.sql', '152_kidem_kaynaklari_ihmal_bildirim.sql', '154_siyaset_arenasi.sql', '155_yargi_duzeni.sql', '156_meclis_sandalye.sql', '157_canli_sinyal_sadece_degisince.sql', '158_kamu_maliyesi.sql', '159_canli_sinyal.sql', 'zz_20261029_npc_rekabet.sql', '160_banka_not_onemlilik.sql', '161_il_ekonomisi.sql', '162_iptal_secim_takvimden_cikar.sql', '163_yargi_sure_sonu.sql', '164_yonetim_portali.sql', '165_secim_gecesi_yayini.sql', '166_halk_hareketleri.sql', '167_yonetim_portali_tek_adim.sql', '168_yonetim_oyuncu.sql', '169_halk_hukumet.sql', '170_halk_uzlasma.sql', '171_yonetim_ayarlar.sql', '172_yonetim_siyaset_ekonomi.sql', '173_yonetim_duyuru_olay_destek.sql', '174_yonetim_sistem_asistan.sql', '175_reklam_panosu.sql', '176_pano_ihale.sql', '177_pano_ihale_bloke.sql', '178_pano_acik_ihale.sql', '179_istemci_hata.sql', '180_bakan_fezleke.sql', '181_kurus_borc_odemeleri.sql', '182_kurus_erken_kapama.sql', '183_ym_fezleke_meclis.sql', '185_borsa_endeks_etki.sql', '186_cek_dongu_engel.sql', '187_sirket_cek_kisiye_yasak.sql', '188_ortak_cari_hesap.sql', '189_sirket_kisi_ticari_odeme.sql', '190_yatirim_kredisi.sql', '191_kredi_odeme_gucu.sql', '192_kredi_kalibrasyon.sql', '193_karikatur_dergisi.sql', '194_dergi_kapat_fiyat_guvenlik.sql', '195_dergi_raf_arsiv_duzelt.sql', '196_ticaret_odasi.sql', '197_valilik.sql', '198_tv_kanallari.sql', '199_sirket_kredi_kapasite_duzeltme.sql', '200_sohbet_gruplari.sql', '201_sohbet_grup_katilim.sql', '200_one_cikan_ozet.sql', '201_finans_guvenlik.sql', '202_finans_denge.sql', '184_metin_sinirlari.sql', '203_cb_yrd_tum_bakanliklar.sql', '204_cb_adayi_mv_adayi_olamaz.sql', '205_gorev_devri_korumasi.sql', '206_magaza_fiyat_2.sql', '207_magaza_gorunum_urunleri.sql', '208_calistay_maliyeti.sql', '209_tv_canli_yayin.sql', '211_tv_yarisma_guvenligi.sql', '212_tv_soru_bankasi_tarih_cografya.sql', '213_tv_soru_bankasi_bilim_matematik_teknoloji.sql', '214_tv_soru_bankasi_kultur_sanat_spor.sql', '215_tv_soru_onizleme_guvenligi.sql', '216_tv_kutunu_sec.sql', '217_tv_kutu_numara_guvenlik.sql', '218_tv_kutu_bankaci_teklif_duzelt.sql', '219_tv_odul_dagit_anket_alias_duzelt.sql', '220_tv_kutunu_sec_secim_onarimi.sql', '221_parti_birlesme_geri_cekme.sql',
  'zz_20261115_gercekci_siyaset_asama1.sql',
  'zz_20261115_cb_bagimsiz_imza.sql',
  'zz_20261115_gercekci_siyaset_oylama_ek.sql',
  'zz_20261115_gercekci_siyaset_onerge.sql',
  'zz_20261115_anayasa_iade_400.sql',
  'zz_20261115_kanun_gercekci_rehber.sql',
  'zz_20261115_kanun_rejim_goster.sql',
  'zz_20261115_butce_teklif_cumhurbaskani.sql',
  'zz_20261115_anayasa_iki_gorusme.sql',
  'zz_20261115_mv_afk_gorev_korumasi.sql',
  'zz_20261115_anayasa_imza_2tur_koruma.sql',
  'zz_20261115_siyaset_oy_sayim_indeksleri.sql',
  'zz_20261115_cb_parti_aday_yuzde5.sql',
  '210_rutbe_lansman_dengesi.sql', 'zz_20261116_tbmm_nisap_oy_koruma.sql', 'zz_20261116_yargi_gozalti_serbest.sql', 'zz_20261115_beta_gercekci_siyaset_kalici.sql', 'zz_20261116_aday_belirleme_dhondt.sql', 'zz_20261116_aday_riza_sifir_oy_koruma.sql', 'zz_20261116_mahkeme_cb_baro_tbmm.sql', 'zz_20261116_belediye_ertesi_gun_ara_secim.sql', 'zz_20261116_ysk_bagimsiz_itiraz_sayim.sql', 'zz_20261116_genel_baskan_secimi_uyeler.sql', 'zz_20261116_mahkeme_bagimsiz_azil_koruma.sql', 'zz_20261116_belediye_oy_disinda_atama_yasagi.sql', 'zz_20261116_belediye_bosluk_otomatik_ara_secim.sql',
  'zz_20261116_baro_mudafi_guvence.sql', 'zz_20261116_kabine_48_saat_kaldir.sql', 'zz_20261116_makam_guvenligi.sql',
  'zz_20261116_gby_yetki_sistemi.sql', 'zz_20261116_il_kongre_sistemi.sql', 'zz_20261116_yk_kurum_gorevleri.sql', 'zz_20261116_kurulus_canli_fiyat_sartlar.sql',
  'zz_20261116_kredi_denge.sql', 'zz_20261116_davet_aktiflik.sql', 'zz_20261116_mod_gorev_finans.sql', 'zz_20261116_kurucu_partiler.sql', 'zz_20261116_kayit_onay_ad_soyad.sql', 'zz_20261117_ad_soyad_profil.sql', 'zz_20261117_hukuk_reformu.sql', 'zz_20261117_kursu_kurumsal.sql', 'zz_20261117_kursu_kurumsal_yanit.sql', 'zz_20261118_moderasyon_merkezi.sql', 'zz_20261118_bildirim_imza.sql', 'zz_20261118_ifade_cagri.sql', 'zz_20261118_sohbet_denetim_bakanlik_dava.sql', 'zz_20261118_mod_gizlilik.sql', 'zz_20261119_mod_cikar_yon.sql',
  // 20.11.2026: duyuru sınırı + yönetici imzası, İstinaf Dairesi, Yardım Masası (20.11 sabahki canlı migration'lara dayanır; onlar yoksa atlanır)
  'zz_20261120_duyuru_sinir_imza.sql', 'zz_20261120_istinaf_dairesi.sql', 'zz_20261120_istinaf_kura.sql', 'zz_20261120_istinaf_teminat.sql', 'zz_20261120_yardim_masasi.sql',
  // 20.11.2026: sohbete yönetim adına yazma (Yardım Masası'ndan SONRA gelmeli: sohbet_oku ve mod_sohbet_nobeti yamaları onun çıktısına uygulanır)
  'zz_20261120_yonetim_sohbet.sql',
  // 21.11.2026: takılan teklifler, Meclis tamsayısı, vekâlet, dönem sınırı, nöbetçi hâkimlik (sıra önemli: teklif_bakim önce)
  'zz_20261121_00_yama.sql', 'zz_20261121_teklif_bakim.sql', 'zz_20261121_meclis_tamsayi.sql', 'zz_20261121_cb_vekalet.sql', 'zz_20261121_cb_donem_siniri.sql', 'zz_20261121_nobetci_hakimlik.sql', 'zz_20261121_mod_sohbet_sekme.sql', 'zz_20261122_kisa_susturma.sql', 'zz_20261122_kucuk_cezalar.sql',
  // 23.11.2026: bağış yapan oyuncuya kazandığı kıdemi ve günlük +1 sınırını bildir (zz_20261121_00_yama'daki _yama yardımcısını kullanır)
  'zz_20261123_bagis_kidem_bildirimi.sql',
  // 23.11.2026: Kullanıcı Sözleşmesi onay kaydı + kayıt kapısı (_yama yardımcısını kullanır; kapı en düşük uygulama sürümüne bağlı)
  'zz_20261123_kullanici_sozlesmesi.sql',
  // 23.11.2026: bağımsız Cumhurbaşkanı imza kampanyası gerçek 72 saat + aday gösteremeyen parti üyeleri (_yama kullanır)
  'zz_20261123_cb_imza_72saat.sql',
  // 23.11.2026: Cihaz yasağı — kalıcı engellenen hesabın cihazından yeni başvuru ve giriş yok (_yama kullanır; kayıt onayı ve sözleşme kapısından SONRA)
  'zz_20261123_cihaz_yasak.sql',
  // 23.11.2026: oyun yöneticisinden oyuncuya özel mesaj ve yazılı uyarı (Yönetime Yaz altyapısı; _yama kullanır)
  'zz_20261123_mod_oyuncuya_yaz.sql',
  'zz_20261123_grup_uye_sinirsiz.sql',
  'zz_20261123_mod_tv_kapat.sql',
  // 23.11.2026: medya ve yayın denetimi (gazete/dergi/kitap/dernek/parti/TV yorumu/pano + kurum yayın durdurma)
  'zz_20261123_medya_denetimi.sql',
  'zz_20261123_mod_kurum_kapat.sql',
  // 23.11.2026: ortak şirket kuruluşunda "record a is not assigned yet" (canlıda düzeltilmişti; depo eşitlemesi)
  'zz_20261123_ortak_sirket_takma_ad.sql',
  // 24.11.2026: Genel Kurul'da söz hakkı (Meclis Başkanı verir) ve söz türüne göre karakter sınırı
  'zz_20261124_meclis_soz.sql',
  // 24.11.2026: sohbette alıntılı yanıt (canlıda mesaj_alinti_20261124; kaynağı depoya alındı). sohbet_oku'yu yeniden yazdığı için sohbet yamalarından SONRA gelir.
  'zz_20261124_mesaj_alinti.sql',
  // 24.11.2026: Ek İşler 2.0 — günlük 5 hak, 20 meslek, yönetilebilir katalog (109'daki ek iş işlevlerinin yerine geçer)
  'zz_20261124_ek_isler_v2.sql',
  // 24.11.2026: Kürsü şikâyet ekranı izni, yönetimin doğrudan kaldırması, 5 dakikada bir paylaşım, Talep kutusu bütün yöneticilere (_yama kullanır)
  'zz_20261124_kursu_denetim_talep.sql',
  // 25.11.2026: dernek başkanı açıklamayı (amacı) sonradan düzeltebilir; günde 3 değişiklik, değişiklik geçmişi
  'zz_20261125_dernek_amac_guncelle.sql',
  // 25.11.2026: derneklerde il başkanlığı (destek #69) ve kitapta yayınevi sahibi / inceleme süresi / yayınevi değiştirme (destek #71); _yama kullanır
  'zz_20261125_dernek_il_baskani.sql',
  'zz_20261125_kitap_yayinevi_degistir.sql',
  // 25.11.2026: şube bedeli yazısı tahsilatla aynı kaynaktan; yönetim kurulu sınırı üye sayısına göre (4 + her 10 üyede 1, en çok 12)
  'zz_20261125_dernek_yk_sube_bedeli.sql',
  // 26.11.2026: Parti il başkanı ataması 81 ilde, o ilde kayıtlı üyeler listesinden (parti_il_uye_listesi; eski uygulama için il_gecici_baskan_ata köprüsü)
  'zz_20261126_il_baskani_atama.sql',
  // 26.11.2026: Yeni oyuncu rehberi (onboarding) — karşılama, İlk Adımlar 2.0 + tek seferlik başlangıç ödülü, ekran ipuçları; ilk_adimlar hızlandırma dizinleri
  'zz_20261126_rehber.sql',
  // 26.11.2026: Sohbette mesaj sabitleme (parti/yönetim/özel grup, en çok 3) + "XXP Parti Sözcüsü" unvanı. sohbet_oku dönüşü yuk_hizlandirma'da.
  'zz_20261126_sohbet_sabitle.sql',
  // 26.11.2026: Mesaj saklama süresi — 30 günden eski kanal sohbetleri ve özel mesajlar her gece silinir (şikâyetli/moderasyonlu ve resmî oturumlar hariç)
  'zz_20261126_mesaj_saklama.sql',
  // 26.11.2026: Kitap dosyası takibi — aşamalar, bildirimler, 72 saatte karar yoksa iade, aynı anda 3 yayınevi, geri çekme, ret gerekçesi
  'zz_20261126_kitap_takip.sql',
  // 26.11.2026: bedelsiz hisse devri (vergi tetikleyicisi 0 ₺'yi reddediyordu) + olağanüstü kurultay imzası yalnız büyük itirazda (yarıdan fazla, bekleme süreleri)
  'zz_20261126_kurultay_imza_devir.sql',
  // 26.11.2026: Yardım Masası kapatma anahtarı + Yönetime Yaz taleplerine otomatik görevli ataması (30 dk devir, 48 saat kapanış, üstlenme)
  'zz_20261126_destek_atama.sql',
  // 26.11.2026: Moderatör yönetim adına yazdığı kendi sohbet mesajını silebilir; kurucu hepsini silip geri açabilir
  'zz_20261126_mod_sohbet_sil.sql',
  // 26.11.2026: Partilerde MYK + seçilmiş Disiplin Kurulu (sevk MYK, karar kurul, savunma, itiraz heyeti, adalet kilitleri); eski disiplin_* RPC'leri yeni akışa köprü
  'zz_20261126_parti_disiplin_kurulu.sql',
  // 26.11.2026: istemci sürüm bildirimi + yeni sürüm oranı %70'i bulunca kurul seçimlerinin kendiliğinden açılması
  'zz_20261126_pdk_otomatik_ac.sql',
  // 26.11.2026: oyuncu kartında Kürsü takip durumu ve takipçi sayısı (Takip et düğmesi)
  'zz_20261126_oyuncu_kart_takip.sql',
  // 27.11.2026: Aday Vitrini (il il MV adayları ve sıraları) + Aday Tanıtım Lansmanı (parti kasası bedeli, canlı salon, alkış, mesaj, haber)
  'zz_20261127_aday_vitrini_lansman.sql',
  // 27.11.2026: Genel Başkan ataması — milletvekili listesine başka ilde yaşayan üye (ikamet şartı yok; kişi tek ilden aday). aday_vitrini_il'i de yeniden yazar, bu yüzden ondan SONRA.
  'zz_20261127_atama_dis_il_aday.sql',
  // 27.11.2026: İl Başkanlığı Masası — il yönetim kurulu yetkileri, karar defteri, il kasası, il mitingi/standı, il açıklamaları, genel merkez yazışması,
  // il başkanı belirleme yöntemi (kongre/atama) ve kurultaydan önce kongre haftası. il_teskilat_detay / il_kongre_tick / il_kongre_ac / il_kongre_oy /
  // il_baskan_gorevden_al'ı yeniden yazar, teskilat_gorev_ver ve parti_miting_duzenle'yi yamalar; bu yüzden il teşkilatı ve miting dosyalarından SONRA.
  'zz_20261127_il_baskanligi_masasi.sql',
  // 27.11.2026: TBMM Genel Kurul salonu — birleşim, yoklama, kürsü (süre + kelime), tutanak, sıralardan söz, alkış/protesto, işaret oylaması,
  // grup önerisi, gündem dışı, genel görüşme, kapalı oturum, disiplin, olağanüstü toplantı. sohbet_yaz'ı _yama ile işaretler (meclis_soz'dan SONRA).
  'zz_20261127_tbmm_genel_kurul.sql',
  // 27.11.2026: 19 ihtisas komisyonu + komisyon salonu, yazılı soru önergesi, dilekçe, halk buluşması, vekil karnesi (Genel Kurul dosyasından SONRA).
  'zz_20261127_tbmm_denetim_vekil.sql',
  // 25.11.2026: Şirket Kazanç Dengesi — kuruluş dönemi verimi, sermayeye bağlı kazanç tavanı, şube tavanı, mağaza satış tavanı, geçiş dönemi.
  // pazar_tahmin / sube_bolge_analiz / sube_pazar_tahmin / halka_arz_net_tahmin'i yeniden yazar, pazar_hesapla / eko_ticaret_tick /
  // npc_isletme_tick / pazar_danisman'ı yamalar (oyun.sd_yama); bu yüzden listenin SONUNDA kalmalı.
  'zz_20261125_sirket_kazanc_dengesi.sql',
  // 26.11.2026: Kademeli Getiri (kişi başına dilimli şirket kazanç tavanı + verimlilik), İstihdam (iş ilanı, başvuru, mesai),
  // Hızlı Açılış Belgesi / Patron Kartı. Kazanç dengesinin işlevlerini _yama ile işaretli yamalar; bu yüzden ondan SONRA gelir.
  'zz_20261126_kademeli_getiri_istihdam.sql',
  // 25.11.2026: YÜK HIZLANDIRMA — Kürsü gündemi/akışı, sohbet açılışı ve unvan önbelleği (canlıda 25.11 akşamı uygulandı).
  // LİSTENİN SONUNDA KALMALI: sohbet_oku, kursu_akis, kursu_gundem ve oyun.unvan'ı yeniden yazan dosyalardan sonra gelir.
  'zz_20261125_yuk_hizlandirma.sql',
  // 27.11.2026: MAĞAZA PAKETİ 2 — 19 yeni ürün (aktif=false), Kürsü vitrini/Gündem manşeti kuyruğu (3 yer + sıra), plaka, mazbata,
  // kutlama, kongre, lansman sahnesi, genel merkez, parti bağışı, hediye/parti kartı, destekçi duvarı. kursu_akis'i (yuk_hizlandirma
  // çıktısı) _yama ile, haberler/magaza_rozetler'i yeniden yazar; magaza_uygula/magaza_durum'u yamalar. Bu yüzden EN SONDA.
  'zz_20261127_magaza_paket2.sql',
  // 28.11.2026: Milletvekili listesi tamamlama — ön seçim/atama sonrası boş sıralar genel seçime kadar GB ya da seçim/teşkilat GBY'si
  // tarafından doldurulur. parti_aday_il / parti_aday_ata / parti_aday_uye_ara / parti_aday_panel / adaylik_geri_cek'i yeniden yazar,
  // parti_aday_yontem_ayarla'yı yamalar; bu yüzden zz_20261127_atama_dis_il_aday.sql'den SONRA.
  'zz_20261128_mv_liste_tamamlama.sql',
  // 28.11.2026: MASAK Finans Masası'na açıldı (tek imzayla karar, moderatör kayıtları görünür) + büyük/şüpheli aktarım tespiti.
  // admin_masak / admin_masak_karar'ı yeniden yazar; mod_merkez, mod_kuyruk_en_eski, admin_transferler*'i yerinde yamalar.
  'zz_20261128_masak_finans_masasi.sql',
  // 28.11.2026: MASAK kapsam genişletme — yeni türler (takipte aktarım, hesap boşaltma, büyük devir, müzayede, elle dosya),
  // masak_liste / masak_dosya_ac / masak_mali_dosya / masak_ayar_kaydet, el koymada banka vadesiz. finans_masasi'ndan SONRA.
  'zz_20261128_masak_kapsam.sql',
  // 28.11.2026: MASAK düzeni — yedek masa MASAK'ı açamaz (mod_yedek_yetkiler), hız freni, inceleme kilidi, karar geçmişi,
  // kurucuya geri alma, risk puanı, para izi, para ağları. admin_masak_karar / masak_mali_dosya'yı işaretli yamalar; kapsam'dan SONRA.
  'zz_20261128_masak_duzen.sql',
  // 28.11.2026: Sandık paneli — public.sandik_ozet(): il kongresi, Disiplin Kurulu, oda, dernek, baro, Meclis içi seçimler ve halk
  // oylaması tek çağrıda (salt okunur, bölümleri hata yalıtımlı). Hiçbir işlevi yeniden yazmaz; sırası önemli değil.
  'zz_20261128_sandik_ozet.sql',
  // 29.11.2026: Şirket kur — public.sirket_kurulus_rakip(): seçilen şirket türünde 81 ilin aktif şirket sayısı (salt okunur, yeni ad).
  'zz_20261129_kurulus_rakip_haritasi.sql',
  // 29.11.2026: İşçi sendikaları — kuruluş, aylık aidat ve başkanlık seçimi, toplu iş sözleşmesi (şirket / ticaret odası), arabulucu,
  // grev oylaması, grev, YHK, miting / sokak / iş bırakma eylemleri, hükümetle uzlaşma. İstihdam ve oda tablolarına dayanır.
  // 27.11.2026: PARTİ GENEL MERKEZLERİ — kademe + inşaat fonu + genel_merkez_panel (canlıda uygulandı; PR #71'den alındı). Mağaza Paketi 2'den SONRA.
  'zz_20261127_genel_merkez.sql',
  'zz_20261129_isci_sendikalari.sql',
  // 29.11.2026: Genel Merkez Kampanyası toplanan + katkıcılar sohbette/Gündem'de; Destekçiler Duvarı teşekkür haberi. magaza_paket2'den SONRA.
  'zz_20261129_gm_destek_gorunurluk.sql',
  // 28.11.2026: Parti Duyuruları kanalı ('duyuru:<parti>') — üyeler okur; GB, GBY ve sözcü yazar; üyelere bildirim.
  // kanal_coz / kanal_baslik / mod_kanal_ad / sohbet_resmi_kanal / sohbet_ozet / sohbet_okunmamis / canli_sinyal_gorur'u işaretli yamalar;
  // bu yüzden sohbet işlevlerini yeniden yazan bütün dosyalardan (yuk_hizlandirma dahil) SONRA, listenin sonunda kalmalı.
  'zz_20261128_parti_duyuru.sql',
  // 29.11.2026: Sohbette görünen ad — sohbet_oku / mesaj_alinti / ozel_alinti / ozel_oku / ozel_liste_asil / sohbet_ozet_asil'e EK 'ad'
  // (profiller.ad_soyad) alanını işaretli yamayla ekler; parti_duyuru dahil sohbet işlevlerini yazan her dosyadan SONRA, en sonda kalmalı.
  'zz_20261129_sohbet_gorunen_ad.sql', 'zz_20261130_secim_yayini_il_sandalye.sql',
  // 30.11.2026: Hukuk büroları (büro kasası, %80/%20, zorunlu temsil, danışmanlık, itibar). Avukatlık/baro/adliye işlevlerini işaretli yamayla genişletir; onlardan SONRA.
  'zz_20261130_hukuk_burolari.sql',
  // 01.12.2026: Baş moderatör kademesi (rütbe 'bas'): üç masanın yetkileri, tek imzalı yaptırım, ekip yönetimi (basmod_*).
  // yk_engelle / yk_sustur / mod_kisit_* / mod_talep_karar / admin_mod_ekip / mod_merkez / mod_sinir'i işaretli yamalar; moderasyon dosyalarından SONRA.
  'zz_20261201_bas_moderator.sql',
  // 01.12.2026: Sohbet unvanı — milletvekili/belediye/oda/vali unvanının yanına parti görevi (GBY, sözcü) eklenir (oyun.unvan_hesap).
  'zz_20261201_sohbet_gby_unvan.sql',
  // 01.12.2026: Şube açınca kazanç düşmesin (pazar_tahmin_ic tavanı, kuruluş koruması) + Sohbet nöbetinde Ad Soyad (mod_sohbet_nobeti).
  'zz_20261201_sube_tavan_ve_nobet_ad.sql',
  // 01.12.2026: Parti adı, kısa adı ve rengi üyelerin oylamasıyla değişir (parti_kimlik_*; eski parti_ad_degistir oylama açar).
  'zz_20261201_parti_ad_renk_oylamasi.sql',
  'zz_20261201_cb_miting.sql',
  // 01.12.2026: Milletvekili sayıları her ekranda aynı (şimdiki parti, kapatılmış hesap hariç, 7 gün filtresi yok).
  'zz_20261201_vekil_sayisi_tutarlilik.sql',
  // 01.12.2026 21:10: GK yoklaması eski 'Yoklamaya katıl' düğmesini sayar (gk_kopru).
  'zz_20261201_gk_yoklama_kopru.sql',
  // 01.12.2026 gece: TBMM — aktif vekile göre yeter sayı, andiçme birleşimi, söz yalnız Başkanlıktan, yönetici ayrıcalığı kaldırıldı,
  // anma günleri, ilk konuşma, galeri selamı, haftalık bülten; moderasyonda kanal etiketi ve otomatik korumanın kaldırılması.
  'zz_20261201_meclis_baskanlik_anma.sql',
  // 01.12.2026 gece: Disiplin Kurulu hızlı süreç + yedek ikamesi + Genel Başkan ataması (parti_disiplin_kurulu'ndan SONRA).
  'zz_20261201_pdk_hizli_atama.sql',
  // 02.12.2026: Milletvekili ara seçimi (tür 'mv_ara'): il seçerek başvuru, genel başkan sıralaması, yalnız boş illerde oy,
  // ara seçim oylarına göre baraj + D'Hondt; genel seçim kurallarına dokunmaz. EN SONDA (sonuclandir/goreve_baslat/oy_ver yamaları).
  'zz_20261202_ara_mv_secim.sql',
  // 02.12.2026: Ara seçim usulü KALICI (Ercan): standart takvim, çakışma korumaları, Yönetim Portalı 'Ara seçim ilan et' (mv_ara_ac).
  'zz_20261202_ara_mv_kalici.sql',
  // 02.12.2026: Olağanüstü kurultay imzası — genel seçimin oy gününden 2 gün sonra bütün partilerde açılır (kalıcı istisna).
  'zz_20261202_kurultay_imza_genel_secim.sql',
  // 02.12.2026: Pazar motoru onarımı (paravan hatası bütün pazar_tick'i geri alıyordu; 61 şirket pazarsız kalmıştı) + sanayi dengesi.
  'zz_20261202_pazar_motoru_onarim.sql',
  // 02.12.2026: NPC alımları hızlandı + şirket kârlılığı (mağaza KDV/tavan kârdan, Toptancı Hali açık, NPC konut alıcısı).
  'zz_20261202_npc_ticaret_hizlandirma.sql',
  // 02.12.2026: Yeni oyuncu yol tarifi — İlk adımlar açıklamaları "nerede" der, eski ekonomi tanıtımı yeni hesaba açılmaz, karşılama kartları (yalnız metin).
  'zz_20261202_yeni_oyuncu_yol_tarifi.sql',
  // 02.12.2026: Yeni oyuncuyu tutma — karşılama ödülü, genel sohbette selam, kısa ilk ek iş + otomatik ücret, dönüş ödülü (yeni_oyuncu_ayar).
  'zz_20261202_yeni_oyuncu_tutma.sql',
  // 02.12.2026: Ara seçimde "ilin bu seçimde yok" engeli listeler kesinleşmeden de (ara_mv_bos ile).
  'zz_20261202_ara_mv_oy_engeli_erken.sql',
  // 02.12.2026: Telefon bildirimleri (FCM) açılışı + bildirim süzgeci (düşük öncelik, toplu/kişisel/özel kotaları, sessiz saat 00–08 ertelemesi),
  // pg_net, push_gizli_dogru. push_aktif ayrıca ve bilinçli açılır.
  'zz_20261202_push_acilis.sql',
  // 02.12.2026: Meclis kanun teklifi kotası ve mükerrer teklif engeli (kanun_teklif_denetim tetikleyicisi).
  'zz_20261202_kanun_teklif_kota.sql',
  // 02.12.2026: Hükümet Sözcüsü makamı (hukumet_sozcu_*).
  'zz_20261202_hukumet_sozcusu.sql',
  // 02.12.2026: MASAK oyuncu incelemesi ("İncelemeye al", İncelemede sekmesi; masak_incele_*). masak_duzen'den SONRA.
  'zz_20261202_masak_inceleme.sql',
  // 03.12.2026: Ana muhalefet = iktidar ve ittifak ortakları dışındaki en büyük grup (ana_muhalefet()).
  'zz_20261203_ana_muhalefet_ittifak.sql',
  // 03.12.2026: Ana muhalefet partisinin genel başkanına "Ana Muhalefet Lideri" unvanı (unvan_hesap). ittifak dosyasından SONRA.
  'zz_20261203_ana_muhalefet_lideri.sql',
  // 03.12.2026: Kitap paneli sırası — yayınevi yöneticisinin bekleyen/stoğu biten kitapları listenin başında (mağazadaki eski uygulama da).
  'zz_20261203_kitap_panel_sira.sql',
  // 03.12.2026: Bakanlık hukuk müşavirliği (kadrolu bakanlık avukatı, giderler bakanlık bütçesinden, kasa birimi ve dava_muvekkil_mi NULL düzeltmesi) + UYAP Avukat Portalı.
  'zz_20261203_bakanlik_hukuk_uyap.sql',
  // 03.12.2026: TBMM Başkanı / TBMM Başkanvekili / <Parti> Grup Başkanvekili unvanları (unvan_hesap). ana_muhalefet_lideri'nden SONRA.
  'zz_20261203_tbmm_unvan.sql',
  // 03.12.2026: Talep kutusunda Kurucu masasına devredilen talepler baş moderatörlere de görünür ve bildirilir (mod_kutu_gorur, devir_eden). bas_moderator'den SONRA.
  'zz_20261203_yonetime_devret_basmod.sql',
  // 03.12.2026: Valilik görev masası, İl Koordinasyon Kurulu, vali karnesi, valinin her yerde önce gelen unvanı (unvan_hesap sarmalayıcı → unvan_hesap_asil),
  // Kürsü'de "T.C. <İl> Valiliği" kurumsal kimliği, CİMER → Valilik, genişleyen il emirleri. Unvan dosyalarından (tbmm_unvan) SONRA.
  'zz_20261203_vali_gorevleri.sql',
  // 04.12.2026: Hoş geldin kıdemi kaldırıldı (karsilama_odul_ver, karsilama_mesaj_tg) + kurumsal hukuk danışmanlığı açıldı ve kurum talebi
  // (hukuk_danismanlik_talep / _talepler / _kurumlarim). zz_20261202_yeni_oyuncu_tutma ve hukuk büroları dosyalarından SONRA.
  'zz_20261204_karsilama_danismanlik.sql',
  // 04.12.2026: Öğretici görevler ("Oyunu öğren": 4 bölüm, ogretici_durum / _isaretle / _odul_al, oyun.ogretici_ayar). rehber dosyalarından SONRA.
  'zz_20261204_ogretici_gorevler.sql',
  // 04.12.2026: Yeni oyuncu yolculuğu: İlk adımlar sırası + gerçek oy kuralı notu (rehber_durum), karşılama kartları, yaşam döngüsü bildirimleri
  // (yeni_oyuncu_yolculuk_tick), sohbette soruya rehber cevabı (yo_soru_tg), onay beklerken cihaz kaydı (cihaz_kaydet) + onay bildirimi.
  // yeni_oyuncu_tutma, push_acilis ve ogretici_gorevler'den SONRA.
  'zz_20261204_yeni_oyuncu_yolculuk.sql',
  // 04.12.2026: Hızlı giriş (temiz başvuru anında açılır, moderatör sonradan inceler: hizli_giris_engel, kayit_sonradan_karar),
  // yeni oyuncuya ilk 72 saatte tanıtım bildirimleri telefona gitmez (push_kisiye_tur), başlangıç ödülü için portre yeter (rehber_durum).
  // yeni_oyuncu_yolculuk'tan SONRA.
  'zz_20261204_yeni_oyuncu_kararlar.sql',
  // 04.12.2026: Mesaj silme (kanalda kendi mesajın; özelde benden/herkesten) + özel mesaj gelen kutusunu boşaltma / konuşmayı silme
  // (ozel_mesaj_sil, ozel_sohbet_sil, ozel_kutu_bosalt, sohbet_mesaj_sil). sohbet ve mod nöbeti dosyalarından SONRA.
  'zz_20261204_mesaj_silme.sql',
  // 04.12.2026: "Oyunu öğren" yalnız yeni başlayanlara (ilk 7 gün VE Vatandaş olmadan önce; ogretici_kapsamda). ogretici_gorevler'den SONRA.
  'zz_20261204_ogretici_yeni_baslayan.sql',
  // 04.12.2026: Valilik ödeneği — valiler İçişleri kasasını doğrudan kullanmaz; il ödeneği, ek ödenek/takviye talebi, Bakan onayı,
  // gerçekçi il emri bedelleri. vali_gorevleri, cimer_cby_vali_icisleri ve sokak eylem dosyalarından SONRA.
  'zz_20261204_valilik_odenek.sql',
  // 04.12.2026: Valiler partisiz ve aday olamaz (atamada partiden düşer, partiye katılamaz; sandığı süren adaylıkta sonuç sonrası).
  'zz_20261204_vali_bagimsiz.sql',
  // 04.12.2026: Valiye tek görev (avukatlık, oda/sendika/dernek başkanlığı yok; devlet görevi alınca valilik biter) + MV belediye başkanı seçilince vekillik otomatik düşer.
  'zz_20261204_vali_tek_gorev.sql',
  // 04.12.2026: Genel başkan tek tuşla istifa (vekil seçme zorunluluğu kalktı; tetikleyici vekâleten GB + olağanüstü kurultay).
  'zz_20261204_gb_tek_tus_istifa.sql',
  // 06.12.2026: Mesaj düzenleme (kendi mesajın, 15 dk, en çok 5 kez; eski hâli moderatöre görünür) — sohbet_oku/ozel_oku 'duzenlendi'/'duzenlenen'.
  // mesaj_silme'den SONRA (sohbet_oku/ozel_oku tam hâlleri onu içerir).
  'zz_20261206_mesaj_duzenleme.sql',
  // 06.12.2026: TBMM Başkanlığı 4. tur kesin sonuç (katılım şartı yok, en çok oy alan seçilir; eşitlikte 3. tur oyu, sonra adaylık sırası).
  'zz_20261206_tbmm_baskan_4_tur.sql',
  // 06.12.2026: Yayımlanmış kitabın haklarını geri alma (baskı tükenip yayınevi 72 saatte yeni baskı yapmazsa ya da yayınevi kapanınca).
  // kitap_yayinevi_degistir, kitap_takip ve kitap_panel_sira'dan SONRA (uc_kitap_islem / uc_kitap_panel yerinde yama).
  'zz_20261206_kitap_haklari_geri_al.sql',
  // 06.12.2026: Yüksek Mahkeme Meclis üyesi seçimi 4. tur kesin sonuç (TBMM Başkanlığı ile aynı usul).
  'zz_20261206_mahkeme_meclis_4_tur.sql',
  // 06.12.2026: şube dengesi (bağımsız şube tavanı + zarar koruması), kadrolu avukat bakanlık adına dava, istinaf erişimi.
  'zz_20261206_sube_istinaf_kadrolu.sql',
  // 06.12.2026: derneğe bağış görünürlüğü (public.dernek_bagis_ozet; yalnız okuma).
  'zz_20261206_dernek_bagis_gorunur.sql',
  // 07.12.2026: ad soyadı reddedilen oyuncu yeni ad yazmadan oynayamaz. yeni_oyuncu_kararlar'dan SONRA.
  'zz_20261207_ad_yenileme_zorunlu.sql',
  // 07.12.2026: kurumların avukat ücretleri şeffaf ve doğru (yalnız gösterim). hukuk_burolari, bakanlik_hukuk_uyap'tan SONRA.
  'zz_20261207_kurum_avukat_ucretleri.sql',
  // 07.12.2026: bakanlık hesap defteri — gerçek ₺ tutarı ve adlı kalemler. EN SONDA (icraat, ihale, program, istinaf işlevlerinin son hâline yama).
  'zz_20261207_bakanlik_defteri.sql',
  // 07.12.2026: yasaklı kelimeli ad başvuruda durur, Kayıt masasında takılmaz.
  'zz_20261207_kayit_yasakli_ad.sql',
  // 07.12.2026: kredi faiz affı Meclis'e 30 günde bir teklif edilebilir. kanun_teklif_kota'dan SONRA.
  'zz_20261207_borc_affi_teklif_ayda_bir.sql',
  // 08.12.2026: mahkeme Meclis üyesi seçiminde oy dökümü + belediye ortak aday alanları. mahkeme_meclis_4_tur'dan SONRA.
  'zz_20261208_destek_1570_1587.sql',
  // 08.12.2026: beta grubu geri bildirimleri (sendika-vali döngüsü, komisyon partisi, CB yrd kabulü, vali unvanı, rekabet panosu, bakanlık danışmanlığı, Valiler Kararnamesi). EN SONDA (yerinde yamalar).
  'zz_20261208_beta_geri_bildirim.sql',
  // 08.12.2026: iş ilanında kâra göre taban maaş (destek #1629). kademeli_getiri_istihdam'dan SONRA (yerinde yamalar).
  'zz_20261208_kardan_taban_maas.sql',
  // 08.12.2026: rapor açıkları, bakan/belediye/vali yardımcısı kadrosu, Asgari Ücret Tespit Komisyonu
  'zz_20261208_rapor_yardimci_asgari.sql',
  // 09.12.2026: kasası eksiye düşen şirket hemen batmaz, konkordatoya girer (destek #1661). pazar_hesapla/ajans_hesapla'nın son hâline yama, EN SONDA.
  'zz_20261209_iflas_yerine_konkordato.sql',
  // 09.12.2026: MASAK'a yalnız riskli işlem dosya olarak düşer (puan eşiği, tek dosya, izleme kaydı). masak_tarama ve masak_* yamalarından SONRA, EN SONDA.
  'zz_20261209_masak_risk_esigi.sql',
  // 09.12.2026: kitap baskı gideri şirket hareketlerinde adıyla yazar (destek #1691). Kitap yamalarından SONRA.
  'zz_20261209_kitap_baski_gideri.sql',
  // 09.12.2026: milletvekili fezlekesi ve dokunulmazlığın kaldırılması. mahkeme_tick, baro_dava_bilgi ve dokunulmazlik_engel'in son hâline yama, EN SONDA.
  'zz_20261209_mv_fezleke.sql',
  // 09.12.2026: haftalık Siyaset Yarışması (yarisma_*). Sorular depoda DEĞİL, yalnız canlı oyun.sy_soru tablosunda.
  'zz_20261209_siyaset_yarismasi.sql',
  // 09.12.2026: mağaza teşvik paketi (Başlangıç Paketi görünür + ikram, kart hatırlatması, abonelik hazırlığı, destek ligi). magaza_durum ve odeme_isle'nin son hâline yama, EN SONDA.
  'zz_20261209_magaza_tesvik.sql',
  // 09.12.2026: Sinema ve Dizi sektörü (sn_*, sinema_*). Kendi içinde kapalı modül; oyun.sirketler'e dokunmaz.
  'zz_20261209_sinema_sektoru.sql',
  // 09.12.2026: sinema ekosistemi (NPC kısa yolları kapalı), büyüme yatırımları, sunucu kapasitesi, kendiliğinden açılış. sinema_sektoru'ndan SONRA (fn_yama).
  'zz_20261209_sinema_ekosistem.sql',
  // 09.12.2026: sinema maliyetleri sabit; haftalık servet ölçümü kaldırıldı.
  'zz_20261209_sinema_sabit_maliyet.sql',
  // 09.12.2026: Müzik sektörü (mzk_*, muzik_*). Sinema altyapısını kullanır; sinema dosyalarından SONRA.
  'zz_20261209_muzik_sektoru.sql',
  'zz_20261209_muzik_mekan_il.sql',
  // 09.12.2026: Vali yetkileri (vyt_*). Sinema ve müzik işlevlerini yamalar; onlardan SONRA.
  'zz_20261209_vali_yetkileri.sql',
  // 09.12.2026: Yatırım tesisleri (yts_*): güneş, rüzgâr, jeotermal, HES, biyogaz, maden, depo, zeytinlik.
  'zz_20261209_yatirim_tesisleri.sql',
  // 09.12.2026: özel sohbetleri listeden tek tek/toplu silme (ozel_sohbetler_sil). mesaj_silme'den SONRA.
  'zz_20261209_sohbet_toplu_sil.sql',
  // 09.12.2026: Belediye başkanı aday vitrini (bel_aday_vitrini) — salt okunur.
  'zz_20261209_bel_aday_vitrini.sql',
  // 09.12.2026: kendi özel mesajını süre sınırı olmadan herkesten silme. mesaj_silme ve mesaj_duzenleme'den SONRA.
  'zz_20261209_mesaj_sil_suresiz.sql',
  // 09.12.2026: Hayır eserleri (hayir_*): eser, ortak kampanya, rozet, vergi indirimi, il talep etkisi, fahri hemşehrilik.
  'zz_20261209_hayir_eserleri.sql',
  // 09.12.2026: Hayır eseri açılış töreni (hayir_toren*): protokol, konuşma, tepki, kurdele. hayir_eserleri'nden SONRA.
  'zz_20261209_hayir_toren.sql',
  // 09.12.2026: Parti değiştiren milletvekili için güncel parti esas (grup kararı bildirimi, vekil sayıları). Destek #1642.
  'zz_20261209_mv_guncel_parti.sql',
  // 09.12.2026: Parti değişince sözcülük ve açık seçim müşahitliği de düşer (eski partinin bildirimi gitmesin).
  'zz_20261209_parti_degisim_gorev.sql',
  // 09.12.2026: Siyaset Müzesi (10 dk önbellek) + kariyer kartı.
  'zz_20261209_siyaset_muzesi.sql',
  // 09.12.2026: Müze salonları (genel başkanlar, seçim arşivi, kanunlar) + ziyaretçi sayacı. siyaset_muzesi'nden SONRA.
  'zz_20261209_siyaset_muzesi_salonlar.sql',
  // 09.12.2026: Müze ilkler/rekorlar genişletme + Merak Kabinesi + önbelleği zamanlanmış görev tazeler. salonlar'dan SONRA.
  'zz_20261209_siyaset_muzesi_merak.sql',
  // 09.12.2026: Destekçiler Onur Listesi + parti Büyük Bağışçılar listesi.
  'zz_20261209_destekci_onur.sql',
  'zz_20261210_medya_vitrin.sql',
  'zz_20261210_destek_oncelik_kaldir.sql',
  'zz_20261210_cb_plaka.sql',
  // 10.12.2026: Aktiflik paketi — 24 saat hesap yaşı, pasif oyuncu, aday ayıklama, vekil devamsızlığı (Anayasa m.84), pasif il başkanı, geri çağırma bildirimi.
  'zz_20261210_pasif_oyuncu.sql',
  // 10.12.2026: Erken seçimde CB aday adaylığı kartı, GB kararı ön seçim günü 22.00, sabit bağımsız CB imza hedefi.
  'zz_20261210_erken_secim_cb_adaylik.sql',
  // 10.12.2026: Büro sahibi kasaya para koyar (sermaye) + ortak arayan kuruluştan pay geri çekme.
  'zz_20261210_buro_yatir_kurulus_cek.sql',
  // 10.12.2026: Şube önizlemesi açılış verimiyle (ilk hafta) gösterilir.
  'zz_20261210_sube_onizleme_verim.sql',
  // 10.12.2026: Borsada küsuratlı payın tamamı satılabilir/alınabilir; hata mesajındaki "%…s" düzeltildi.
  'zz_20261210_borsa_kesirli_pay.sql',
  // 10.12.2026: Konut/dükkân NPC alıcı fiyat sınırı portföyde gösterilir; sınır üstü fiyatta bildirim.
  'zz_20261210_konut_npc_tavan.sql',
  // 10.12.2026: Belediye seçiminde canlı sayım (seçim gecesi yayını 'bel' türünü de kapsar).
  'zz_20261210_belediye_canli_sayim.sql',
  // 10.12.2026: Seçim sonuçları vitrini — Seçim sekmesinde 24 saat canlı sayım ve resmî sonuçlar (secim_sonuc_vitrini).
  'zz_20261210_secim_sonuc_vitrini.sql',
  // 10.12.2026: Aynı saatteki belediye tekrar seçimleri için tek seçim gecesi bildirimi (secim_gecesi_tick).
  'zz_20261210_tekrar_secim_tek_bildirim.sql',
  // 11.12.2026: Belediye sayımında klasik seçim ekranına da canlı sayım kartı verisi (mağazadaki eski telefon sürümleri için).
  'zz_20261211_belediye_sayim_eski_telefon.sql',
  // 11.12.2026: Adaylıktan sandık kapanana kadar (oylama sürerken de) çekilme, oy iadesi, CB 2. tur ikamesi; tek Adaylıklarım listesi; görevdeki vali havuzdan tek adımda çıkar.
  'zz_20261211_adaylik_her_an_cekilme.sql',
  // 11.12.2026: Yüksek Mahkeme Başkanı unvanı (görevdekine) + Siyaset Müzesi Yüksek Mahkeme Başkanları salonu; adliye_atama_kayit.sira.
  'zz_20261211_ym_baskan_unvan_muze.sql',
  // 12.12.2026: Destek düzeltmeleri — belediye ara seçiminde önce adaylık sonra ön seçim; şikâyetle susturmada yaptırım kaydı; kısa görevde vaat cezası yok.
  'zz_20261212_destek_duzeltmeleri.sql',
  // 13.12.2026: Siyaset Yarışması — sonuçta şık yüzdeleri (dagilim; eski telefonlar için açıklama satırına yazıyla) + sy_cevap_soru dizini.
  'zz_20261213_siyaset_yarismasi_yuzde.sql',
  // 13.12.2026: Milletvekili parti geçişi gerçek usul — Genel Başkan onayı, 48 saatte kendiliğinden kabul (mv_parti_basvuru).
  'zz_20261213_mv_parti_basvuru.sql',
  // 14.12.2026: Olağanüstü kurultay imzası 3 gün parti üyeliği; vekil geçişinde GB onayı GB'nin uygulama sürümüne göre; teknoloji fabrikası satış rehberi + Elektronik Mağazası yerli tedarik.
  'zz_20261214_imza_vekil_teknoloji.sql',
  // 14.12.2026: Kuyumcu/döviz — borsa altın/döviz fiyatı çarşı kuruyla tek, borsa komisyonu altın %1,5 döviz %1, saatlik halk müşterisi (meslek_npc_tick).
  'zz_20261214_kuyumcu_doviz_carsi.sql',
  // 11.12.2026: YÜK KALKANI 2 — sık yoklanan ~60 okuma işlevi için sunucu tarafı yanıt önbelleği, ön-istek kancası, seçim anında
  // kademeli geçiş ve kritik anda önceden 2. kademe. İşlevleri SARAR (asıl gövde oyun.<ad>_asil olur); bu yüzden o işlevleri
  // yeniden yazan bütün dosyalardan SONRA, LİSTENİN SONUNDA kalmalı. Sonradan yeniden yazılan işlevi kalkan2_bakim 5 dk içinde yeniden sarar.
  // 16.12.2026: Milletvekili yardımcı olamaz — Anayasa m.82 gerekçeli uyarı (makam_yrd_engel).
  'zz_20261216_mv_bakan_yrd_mesaj.sql',
  // 16.12.2026: Kıdem cezaları — kesinleşen cezalar kıdemi yüzdeyle düşürür (tetikleyiciler), iade, kidem_ceza_kurallari/kidem_sicilim.
  'zz_20261216_kidem_dusus.sql',
  'zz_20261211_kalkan2_altyapi.sql',
  // 16.12.2026 (Destek #2449): Vali atandığı ilin kahvesini taşınmadan görür/yazar ('vilayet' kanalı). Kalkanın
  // asıl gövdesini (sohbet_ozet_asil) yamaladığı için kalkandan SONRA çalışır; yamalar tekrar çalıştırılınca atlanır.
  'zz_20261216_vali_il_kahvesi.sql',
  // 16.12.2026: MASAK denetçi puanlaması (kanıt kapısı) + karar önerisi; masak_json'u yerinde yamalar.
  'zz_20261216_masak_denetci.sql',
  // 16.12.2026: Moderasyon Merkezi yenileme — sohbet kanal dizini, Kürsü/Medya iş kuyrukları, pano tasarımı ve pano şikâyetleri.
  // Var olan mod_merkez / mod_sohbet_nobeti / mod_medya_akis / pano_sikayet gövdelerini yerinde yamalar (tekrar çalıştırılınca atlar).
  'zz_20261216_mod_merkezi_yenileme.sql',
  // 16.12.2026: E-posta yazım denetimi (yönetim listesi) — bağımsız, yalnız okuma.
  'zz_20261216_eposta_yazim_denetimi.sql',
  // 16.12.2026: Afet ve Sigorta Merkezi — afet ilanı/müdahale/hasar, yardım fonu, işletme poliçesi 2.0;
  // sigorta_afet_gunluk_isle'deki takma ad çakışması düzeltildi (25 Ekim'den beri her gün hata veriyordu).
  'zz_20261216_afet_sigorta_merkezi.sql',
  // 16.12.2026: CİMER başvuru devri (havale) — muhatap makam, görev alanına girmeyen başvuruyu gerekçeyle
  // ilgili kuruma devreder. cimer_json ve cimer_karne gövdelerini yerinde yamalar (tekrar çalıştırınca atlar).
  'zz_20261216_cimer_devir.sql',
  // 16.12.2026: Sokak eylemleri — sahaya yalnız o ilin valisi ve bakanlar çıkar; müzakere masası (hükümet temsilcisi ile
  // düzenleyen arasında özel görüşme, ortak mutabakat metni, uzlaş/reddet, tarafların ayrı açıklamaları).
  'zz_20261216_sokak_saha_muzakere.sql',
  // 16.12.2026: Parti ve dernekler eylem başladıktan sonra taraf açıklar (eyleme katılır ya da hükümetin yanında durur).
  'zz_20261216_sokak_kurum_taraf.sql',
  // 17.12.2026: Kürsü — genel başkanın yetkilendirdiği GBY ve parti sözcüsü parti hesabından kurumsal paylaşım yapar.
  'zz_20261217_kursu_parti_yetki.sql',
  // 17.12.2026: "Yetki dağıtımı" kartı parti numarasız çağırıyordu ("sunucuda henüz açılmadı"); parti_yetki_durum ve
  // parti_detay numara gelmezse çağıranın kendi partisini esas alır. Gövdeleri yerinde yamalar; EN SONDA kalmalı.
  'zz_20261217_parti_yetki_partisiz_cagri.sql',
  // 17.12.2026: pasif belediye başkanı artık düşüyor; ihmal_tick'teki "görevden alınmadı" bildirimi yalnız CB için kalır.
  'zz_20261217_ihmal_bel_cikar.sql',
  // 17.12.2026: Vali yardımcısına yetki devri — vali makam ajandasından izin verirse yardımcısı valilik yetkilerini
  // (toplantı yasağı, etkinlik saati, il yatırım programı, festival, teşvik ili, duyuru, takdir) kullanır.
  // vyt_islem, vali_yetki_durum, vali_yetki_masa, vali_duyuru_yap, vali_takdir_ver ve resmi_program_yap gövdelerini yerinde yamalar.
  'zz_20261217_vali_yrd_yetki_devri.sql',
  // 17.12.2026: Vali atandığı ile kendiliğinden taşınır (tetikleyici), görevdeyken başka ile taşınamaz.
  'zz_20261217_vali_ikamet.sql',
  // 17.12.2026: Eylemlerin kura etkisi (il büyüklüğü, kırmızı alarm, süre; tavan %12), kurun hızlı tepkisi, eylem ajans haberi.
  'zz_20261217_kur_eylem_etkisi.sql',
  // 17.12.2026: Genel anket — yönetimin açtığı, herkesin 1 oy kullandığı anket (yeni tablolar + 2 RPC + zamanlayıcı adımı).
  'zz_20261217_genel_anket.sql',
  // 20.12.2026: Adliye delil dosyası — oyun kaydı (mesaj/özel/para/Kürsü) + fotoğraf delili (Storage: adliye-delil).
  'zz_20261220_adliye_delil.sql',
  // 20.12.2026: Destek masasına delil — Yönetime Yaz talebine oyun kaydı / fotoğraf (destek_ek_*).
  'zz_20261220_destek_delil.sql',
  // 20.12.2026: Kıdem yükseldikçe kazanç azalır (oyun.kidem_carpan, cüzdan tetikleyicisi), Fiyat Tarifesi notları.
  'zz_20261220_kidem_azalan_kazanc.sql',
  // 20.12.2026: Dünya Masası zamanlayıcısı (günde iki kez; sistem kapalıyken etkisiz).
  'zz_20261220_dunya_zamanlayici.sql',
  // 20.12.2026: Dünya Masası — ülke ülke Hazine katkısı (±5 milyar/gün tavan) ve dünya dengeleri (rakip/dost ülkeler).
  'zz_20261220_dunya_denge_ticaret.sql',
  // 20.12.2026: Dünya Masası katkısı kazanç eğilimli (en çok +5 / −2,5 milyar ₺ günde).
  'zz_20261220_dunya_katki_pozitif.sql',
  // 20.12.2026: Dünya Masası 2 — anlaşmalar + Meclis onayı, büyükelçiler (makam 'elci'), savunma ihaleleri; faz2 düğmesi.
  'zz_20261220_dunya_anlasma_elci_ihale.sql',
  // 20.12.2026: Destek talebinde çıkar çatışması — açık dava/icra/kredi ilişkisi olan moderatöre atanmaz, üstlenemez, yanıtlayamaz.
  'zz_20261220_destek_cikar_catismasi.sql',
  // 20.12.2026: İcra bildirimi Adliye'deki "Kredi icra mahkemesi" kartını gösterir.
  'zz_20261220_icra_bildirim_yeri.sql',
  // 20.12.2026: Celal Kara bildirimleri — pano tavanı, genel kurul ad harcı, NPC şube geliri, müzayede.
  'zz_20261220_celal_duzeltmeler.sql',
  // 20.12.2026: Profil "Siyasi geçmiş" listesine valilik dönemleri (Destek #2939).
  'zz_20261220_siyasi_gecmis_valilik.sql',
  // 20.12.2026: Siyasi ve Hukuki İşlerden Sorumlu GBY parti adına dava açabilir (Destek #2940).
  'zz_20261220_gby_hukuk_dava.sql',
  // 20.12.2026: Bakan yardımcısına yetki devri (Destek #2965) — bakan makam ajandasından izin verirse yardımcı masada
  // icraat, etkinlik, saha ziyareti, açıklama ve Kürsü bakanlık hesabını kullanır. Vali yetki devrinden SONRA kalmalı.
  'zz_20261220_bakan_yrd_yetki_devri.sql',
  // 21.12.2026: Ad soyad / kullanıcı adı reddi — hedef açıkça seçilir (ad, kullanıcı adı, ikisi); moderatör ad soyad ve
  // kullanıcı adı değiştirir; reddedilen oyuncu düzeltene kadar işlem yapamaz; bilinen kişi adına benzeyen ad ön onaydan geçmez.
  'zz_20261221_ad_kad_red_duzelt.sql',
  // 21.12.2026: Parti logosu — GB logo yükler (parti-logo deposu), moderatör onaylar; onaylı logo amblem alanına 'logo/<yol>' yazılır.
  'zz_20261221_parti_logo.sql',
  // 21.12.2026: Logo standardı geçişi — standarttan önce onaylanan logolar beklemeye takılmadan bir kez yeniden gönderilebilir.
  'zz_20261221_parti_logo_standart.sql',
  // 21.12.2026: Parti sosyal medya hesapları (X, Instagram) — GB ekler, moderatör onaylar, parti sayfasında görünür.
  'zz_20261221_parti_sosyal.sql',
  // 21.12.2026: Kurum sosyal medya hesapları (CB, TBMM, YM, bakanlık, valilik, belediye, oda, baro, dernek, sendika, gazete, TV); mod_sosyal_* ortak kuyruk.
  'zz_20261221_kurum_sosyal.sql',
  // 22.12.2026: Moderasyon Merkezi "ekip çevrimiçi" kutusu tıklanır — mod_merkez yanıtına 'ekip_liste' (kim çevrimiçi) eklenir.
  'zz_20261222_mod_ekip_cevrimici.sql',
  // 22.12.2026: Gizli baş moderatör — rutbe_gizli işaretli baş moderatörün rütbesi/yönetici yetkisi diğer moderatörlere gösterilmez (ekip_liste'den SONRA çalışmalı).
  'zz_20261222_mod_bas_gizli.sql', 'zz_20261222_genel_baskanlik_makami.sql', 'zz_20261222_gby_aday_yetkisi.sql',
  // 22.12.2026: Otomatik sohbet mesajları moderatör koduyla değil "Otomatik Mesaj" imzasıyla görünür (sohbet işlevlerinden SONRA çalışmalı).
  'zz_20261222_otomatik_mesaj_imza.sql',
  // 22.12.2026: Randevu ve Ziyaret — planlı randevu (15 dk), heyet görüşmesi (30 dk), açık ziyaret (esnaf/halk/STK/teşkilat); oda = sohbet kanalı gr:<id>.
  'zz_20261222_gorusme.sql',
  // 22.12.2026: Görüşme odasının sohbet kapısı (kanal_*), moderatör görünürlüğü, makam ajandasından tek tık "esnaf ziyareti"nin kalkması.
  'zz_20261222_gorusme_kanal.sql',
  // 22.12.2026: Dernek Merkezi; sohbet kapısı yaması gorusme_kanal'dan SONRA çalışmalı.
  'zz_20261222_dernek_merkez.sql', 'zz_20261222_dernek_merkez_onarim.sql', 'zz_20261222_mod_bas_gizli_2.sql',
  // 22.12.2026: Genel Kurul devam cetveli (yalnız okuma; tbmm_genel_kurul'dan SONRA).
  'zz_20261222_gk_devam_cetveli.sql', 'zz_20261222_gk_oy_cetveli.sql',
  // 22.12.2026: Çoklu hesap menüsü yalnız son 7 günün açık kümelerini sayar/gösterir (mod_merkez yamalarından SONRA).
  'zz_20261222_coklu_hesap_temiz.sql',
  // 22.12.2026: Makam görevleri (gby, il_bsk, oda_bsk, baro_bsk, elci + yardımcılara yeni programlar) ve kurum anketi (parti, baro, Yüksek Mahkeme aday anketi).
  // Dernek oylamasını (dernek_merkez) okur; resmi_program_yap'ı yerinde yamalar: makam ajandası dosyalarından SONRA gelmeli.
  'zz_20261222_makam_gorev_anket.sql',
  // 22.12.2026: Şirket Masası — tek çağrıda şirket panosu, kapatma önizlemesi, toplu işlem, tasfiye kapısı, kuruluş koruması istisnası.
  'zz_20261222_sirket_masasi.sql',
  // 22.12.2026: Cumhurbaşkanlığı Kriz Masası (görüşme odası altyapısına tur = 'kriz') + moderatör anket listesi.
  // gorusme_kapat / gorusme_tick / gorusme_merkez / gorusme_ozet / gorusme_beyan ve kurum_anket_ozet'i yerinde yamalar: ikisinden de SONRA gelmeli.
  'zz_20261222_kriz_masasi.sql',
  // 22.12.2026: Yılın Enleri ödül gecesi (aday gösterme › oylama › 31 Aralık canlı tören; rozet arena_odul'a) ve Siyasi Pusula (yeni oyuncuya 5 soru + en yakın 3 parti).
  'zz_20261222_yilin_enleri.sql', 'zz_20261222_siyasi_pusula.sql', 'zz_20261223_pusula_millet_ekseni.sql',
  // 22.12.2026: Siyaset Yarışması her cuma 20.30 (sy_tick'i yerinde yamalar; yarışma dosyalarından SONRA).
  'zz_20261222_siyaset_yarismasi_cuma.sql', 'zz_20261222_siyaset_yarismasi_hep_cuma.sql',
  // 22.12.2026: Belediyelere bakanlık yardımı (başvuru, karar, doğrudan gönderme). bk_tur_ad'ı yeniler: bakanlik_defteri'nden SONRA.
  'zz_20261222_belediye_yardim.sql', 'zz_20261222_belediye_yardim_tum.sql',
  // 22.12.2026: Yarışmaya oyun içi canlı sorular (sy_hazirla'yı yeniden tanımlar; yarışma dosyalarından SONRA).
  'zz_20261222_yarisma_oyun_ici.sql',
  // 22.12.2026: Parti kararları (ideoloji, tüzük, ad) son 3 günde aktif üyelerin çoğunluğuyla. Tüzük/kimlik/karar dosyalarından SONRA (yerinde yamalar).
  'zz_20261222_parti_aktif_cogunluk.sql',
  // 22.12.2026: Anket sonucunu kim görür (herkese açık / yalnız yönetim). Anket ve dernek dosyalarından SONRA (yerinde yamalar).
  'zz_20261222_anket_sonuc_gorunurluk.sql',
  // 22.12.2026: Yılın Enleri'ne 4 yeni dal (vali, parti, şirket, il başkanı). yilin_enleri.sql'den SONRA (yerinde yamalar).
  'zz_20261222_yilin_enleri_yeni_dallar.sql', 'zz_20261223_yilin_enleri_aday_listesi.sql', 'zz_20261223_yilin_enleri_tam_liste.sql', 'zz_20261223_yilin_enleri_final.sql', 'zz_20261223_yilin_enleri_finalist_esitlik.sql',
  // 22.12.2026: Kurum kararı — anket sonucunu başkan uygular/uygulamaz; Baro avukatlık taban ücreti. makam_gorev_anket'ten SONRA.
  'zz_20261222_kurum_karar.sql',
  'zz_20261222_kimlik_unvan.sql',
  // 22.12.2026: Siyasi geçmişte GB/GBY, kendi panosunu yenileme, belediye ara seçiminde 24 saat başvuru (yerinde yamalar).
  'zz_20261222_oneri_uc_kural.sql',
  'zz_20261222_serbest_kanun_engel.sql',
  'zz_20261222_parti_kur_mesaj.sql',
  'zz_20261222_hizmet_ihalesi_bildirim.sql',
  'zz_20261222_kitap_rekabet_hiz.sql',
  // 22.12.2026: Genel Kurul — Başkanlık gündem dışı sözü birleşim sürerken verir; devamsızlık oylamasını Başkanlık başlatır (yerinde yamalar; en sonda).
  'zz_20261222_gk_gundem_disi_devamsizlik.sql',
  // 22.12.2026: Başkanlık salonda yokken otomatik söz ve gündem akışı (gk_ilerlet yerinde yama; öncekinden SONRA).
  'zz_20261222_gk_baskanlik_yokken_akis.sql',
  // 22.12.2026: oyuncu şikâyetinde açıklama + son mesajlar; tek şikâyet hakkı hatası.
  'zz_20261222_oyuncu_sikayeti_icerik.sql',
  // 22.12.2026: parti logosunda zorunlu değişim süresi (parti_logo'dan SONRA; parti_logo_durum yerinde yama).
  'zz_20261222_parti_logo_zorunlu.sql',
  // 23.12.2026: Kanun teklifinde yanıltma önlemi (resmî başlık, konu uyuşmazlığı, tavsiye notu). Bütün kanun teklifi dosyalarından SONRA (yerinde yamalar; en sonda).
  'zz_20261223_kanun_yaniltma_onlem.sql',
  // 23.12.2026: Kütüphanem — satın alınan kitaplar (yalnız okur; medya_denetimi'nden SONRA).
  'zz_20261223_kutuphane.sql',
  // 23.12.2026: destek #3371, #3325 (yerinde yamalar; en sonda).
  'zz_20261223_destek_duzeltmeleri.sql',
  // 23.12.2026: Kurum sosyal medya hesapları kaldırıldı, yalnız partilerde (kurum_sosyal'dan SONRA).
  'zz_20261223_kurum_sosyal_kapat.sql',
  // 23.12.2026: destekten gelen 4 öneri: valiler kanalı, il başkanları toplantısı, satılmayan daire kirası, dava konusu (yerinde yamalar; en sonda).
  'zz_20261223_oneriler.sql',
  // 23.12.2026: Gazete satışı İlan Meydanı'nda (medya devri kurallarına ve oneriler.sql'deki yama_tek'e dayanır; en sonda).
  'zz_20261202_medya_devir.sql', 'zz_20261223_gazete_ilan.sql', 'zz_20261223_tv_dergi_ilan.sql',
  // 24.12.2026: Yönetim panelinde ad soyadla oyuncu arama (mod_bas_gizli'den SONRA; yerinde yama).
  'zz_20261224_yonetim_arama_ad_soyad.sql',
  // 24.12.2026: destek talebi — yanıtlanan sekmesi, portal yanıtı sohbete işlenir (destek_atama'dan SONRA; yerinde yama).
  'zz_20261224_destek_kapanma.sql',
  // 24.12.2026: destek masası düzeltmeleri — haftalık tavan bildirimi + mağaza tavan göstergesi, baro teklif sayısı (yerinde yama).
  'zz_20261224_destek_duzeltmeleri.sql',
  // 24.12.2026: kredi ara ödemesinde faiz indirimi + Yüksek Mahkeme dosya ödeneği (yatirim_kredisi_ode'nin son hâli burada).
  'zz_20261224_kredi_ara_odeme_yargi_odenek.sql',
  // 24.12.2026: milletvekili ara seçimi de seçim gecesi canlı yayınında (yerinde yama; 165 ve sonraki yayın dosyalarından SONRA).
  'zz_20261224_ara_mv_canli_yayin.sql',
  // 24.12.2026: destek #3503 — atanmış yönetici (CEO) yayınevinde kitap basabilir (bütün kitap dosyalarından SONRA; yerinde yama).
  'zz_20261224_yayinevi_yonetici.sql',
  // 24.12.2026: destek #3511 (il ayrıntısı ara seçim adayı) ve #3517 (iş ilanı listesi sınırı); yerinde yama.
  'zz_20261224_destek_duzeltmeleri_b.sql',
  // 24.12.2026: tarafı kalmayan dava düşer (#3516) + projeden alınan daireye haftalık kira (#3508).
  'zz_20261224_dava_taraf_daire_kira.sql',
  // 24.12.2026: 27 Aralık milletvekili ara seçimi — parti ön seçimi ve planlı açılış (bütün ara_mv dosyalarından SONRA).
  'zz_20261224_ara_mv_onsecim.sql',
  // 24.12.2026: destek #3522/#3533 — temettü ve A.Ş. dönüşümü hata metinleri (yerinde yama).
  'zz_20261224_temettu_as_mesaj.sql',
  // 24.12.2026: baro resen soruşturma, gazete yazısını geri çekme, aday olan pano işletmecisine tek pano (yerinde yama).
  'zz_20261224_uc_oneri_baro_gazete_pano.sql',
  // 24.12.2026 gazete ve TV kanalı adı değiştirme (gazete_detay ve tv_kanal_detay'ın son halinden sonra).
  'zz_20261224_medya_ad_degistir.sql',
  // 24.12.2026 "İflas riski" rozeti yalnız zarardaki şirkette.
  'zz_20261224_iflas_riski_karda.sql',
  // 24.12.2026 Genel Başkanlık makamı görevleri (zz_20261222_makam_gorev_anket'ten SONRA; yerinde yama).
  'zz_20261224_gb_makam_gorev.sql',
  // 24.12.2026 milletvekili ara seçiminde ittifak tablosu ve ittifak kilidi (165 ve 07'den SONRA).
  'zz_20261224_ara_ittifak_baraj.sql',
  // 25.12.2026 parti birleşmesi yerel ara seçimlerde kilitlenmez (Destek #3560).
  'zz_20261225_parti_birlesme_yerel_ara_secim.sql',
  // 25.12.2026 ara seçime başvuran makam sahibine görev kaybı uyarısı (Destek #3565; zz_20261224_ara_mv_onsecim'den SONRA; yerinde yama).
  'zz_20261225_ara_mv_gorev_uyari.sql',
  // 25.12.2026 Şirket Masası'nda birikmiş günlük kâr payı (Destek #3539; yerinde yama).
  'zz_20261225_masa_gunluk_hak.sql',
  // 25.12.2026 valiye okul tatili, halk bildirimleri ve belediye ihale raporu (Destek #3547/#3551; zz_20261217_vali_yrd_yetki_devri'den SONRA; yerinde yama).
  'zz_20261225_vali_uc_oneri.sql',
  // 25.12.2026 Yılın Enleri: tören öncesi hesabı kapatılan aday ödül almaz (zz_20261223_yilin_enleri_final'den SONRA; yerinde yama).
  'zz_20261225_yilin_enleri_yasakli.sql',
  // 25.12.2026 Makam Görevleri: bakanlıklara Hazine'ye gelir getiren icraatlar, 27 makama 152 yeni görev, Masandaki Dosya (kapalı kurulur; kriz masasından SONRA).
  'zz_20261225_makam_gorevleri.sql',
  // 25.12.2026 milletvekili ara seçiminde adaylık teklifi (ara_mv dosyalarının hepsinden SONRA; yerinde yama).
  'zz_20261225_ara_mv_teklif.sql',
  // 25.12.2026 genel ve belediye seçimlerinde adaylık teklifi (aday belirleme, liste tamamlama ve ara_mv_teklif'ten SONRA; yerinde yama).
  'zz_20261225_aday_teklif_kalici.sql',
  // 26.12.2026 oyunun resmî X, TikTok ve Instagram hesapları (yalnız uygulama ayarı).
  'zz_20261226_resmi_hesaplar.sql',
  // 26.12.2026 Mali İşler yetkili genel başkan yardımcısı panoyu parti kasasından öder (Destek #3691; pano ve parti yetki dosyalarından SONRA; yerinde yama).
  'zz_20261226_pano_mali_yetki.sql',
  // 26.12.2026 Büyükelçiler Kurulu sohbeti; inşaatta NPC kâr sınırı ve kasaya girecek para (Destek #3692/#3681; zz_20261223_oneriler'den SONRA; yerinde yama).
  'zz_20261226_elciler_kurulu_konut_net.sql',
  // 26.12.2026 eşit payda şirket kontrolü yöneticide; hak uyarısında ortağın adı (Destek #3685; 85 ve sirket hakkı dosyalarından SONRA; yerinde yama).
  'zz_20261226_esit_pay_kontrol.sql',
  // 26.12.2026 dernek seçimi süresi dolunca kendiliğinden sonuçlanır (Destek #3690).
  'zz_20261226_dernek_secim_tick.sql',
  // 26.12.2026 seçim barajı süren milletvekili ara seçiminde değişmez, seçim bitince uygulanır (Destek #3705; kanun dosyalarından SONRA; yerinde yama).
  'zz_20261226_baraj_ara_secim.sql',
  // 26.12.2026 siyasi geçmişte 22.12 öncesi biten genel başkan yardımcılıkları (Destek #3710; oneri_uc_kural'dan SONRA).
  'zz_20261226_gby_gecmis_doldur.sql',
  // 26.12.2026 Profilim › Görevlerim ve üyeliklerim (Destek #3704; yalnız okur; ilgili bütün tablolardan SONRA).
  'zz_20261226_profil_gorevlerim.sql',
  // 26.12.2026 Meclis'in kanunla belirlediği beş yeni konu (Destek #3714; kanun, mevzuat, istihdam ve parti dosyalarından SONRA; yerinde yama).
  'zz_20261226_meclis_yeni_kurallar.sql',
  // 26.12.2026 Meclis'e beş konu daha + anket yasağı düzeltmesi (birinci bölümden ve pazar, ajans, gözaltı dosyalarından SONRA; yerinde yama).
  'zz_20261226_meclis_yeni_kurallar_2.sql',
  // 26.12.2026 Silinen hesabın Kürsü takip kayıtları (Destek #3726).
  'zz_20261226_silinen_hesap_takip.sql',
  // 26.12.2026 Mali İşler yetkili yardımcı ajans siparişini parti kasasından öder; genel başkanın ajansına/panosuna parti parası aktarılamaz (Destek #3691; pano_mali_yetki'den SONRA; yerinde yama).
  'zz_20261226_ajans_mali_yetki.sql',
  // 26.12.2026: grup düşmesi, kapatma oylaması, davayı geri çekme, aday anketi
  'zz_20261226_destek_dort_karar.sql',
  // 26.12.2026 ilişkili ajansa parti onayıyla sipariş (ajans_mali_yetki ve destek_dort_karar'dan SONRA).
  'zz_20261226_ajans_iliskili_onay.sql',
  // 26.12.2026 rehber yazılarında Ek İşler'in yeri: Hesabım (rehber, öğretici ve soru cevap dosyalarından SONRA; yerinde yama).
  'zz_20261226_ek_is_yeri_yazi.sql',
  // 26.12.2026 kart iptali ve devlet kredisi ara ödemesinde faiz indirimi (181 ve bankacılık dosyalarından SONRA).
  'zz_20261226_kart_iptal_kredi_ara.sql',
  // 26.12.2026 Elektronik Mağazası ürün çeşidi ve kâr hakkı devri (npc_isletme_tick'i yazan dosyalardan SONRA; yerinde yama).
  'zz_20261226_elektronik_magaza_cesit.sql',
  // 26.12.2026 stoklu mağazalarda atlanan satış turları (elektronik_magaza_cesit'ten SONRA; yerinde yama).
  'zz_20261226_npc_tur_atlama.sql',
  // 27.12.2026 yerli üreticiden alınan malın rafını seçme (elektronik_magaza_cesit'ten SONRA).
  'zz_20261227_yerli_urun_secimi.sql',
  // 26.12.2026: kapanan şirketin pano geliri ortağa (Destek #3749); kitap baskı fiyatı açığı (Destek #3754)
  'zz_20261226_kapali_sirket_pano.sql',
  'zz_20261226_kitap_baski_fiyat.sql',
  // 26.12.2026: dernek başkanı derneğin adını değiştirir (Destek #3758)
  'zz_20261226_dernek_ad_degistir.sql',
  // 27.12.2026 fezlekeden açılan kamu davasında davacı kamudur, geri çekilemez (mv_fezleke, adliye, baro ve delil dosyalarından SONRA; yerinde yama).
  'zz_20261227_kamu_davasi_davaci.sql',
  // 27.12.2026 onaylı üye alımı (partiye_katil, gbm_cv, gbm_panel, gby_yetki ve pdk_myk dosyalarından SONRA; yerinde yama).
  'zz_20261227_uye_alim_onay.sql',
  // 27.12.2026 gerçekçi karakter, Giyin Kuşan mağazası, makam odası, ziyaret fotoğrafı ve albüm (kimlikler, afis_dogrula ve hesabimi_sil'i yazan dosyalardan SONRA; yerinde yama).
  'zz_20261227_karakter_magaza.sql', 'zz_20261227_karakter_yeni_secenek.sql',
  // 27.12.2026 mağaza: görünüm değiştirme ve parti geçmişini temizleme (karakter, gbm_cv, uye_alim, siyaset müzesi ve mağaza paketi dosyalarından SONRA; yerinde yama).
  'zz_20261227_gorunum_ve_parti_gecmisi.sql',
  // 27.12.2026 ikinci vitrin: yeni kıyafetler, makam eşyaları, Atatürk portresi ve Türk bayrağı (karakter mağazasından SONRA)
  'zz_20261227_vitrin_iki.sql',
  // 27.12.2026 müzayede hiç boş kalmaz: 81 İl Koleksiyonu (140_muzayede'den SONRA)
  'zz_20261227_muzayede_surekli.sql',
  // 28.12.2026 Kıraathane: oyuncular arası tavla (bağımsız tablolar; kapalı başlar)
  'zz_20261228_kiraathane.sql',
  'zz_20261228_oyun_salonu.sql',
  'zz_20261228_buyuk_duvar.sql',
  // 28.12.2026 Parti oyunları: Kulaktan Kulağa Manşet ve Tercüman (oyun_salonu ve buyuk_duvar'dan SONRA; salon_sayilar/salon_ek/salon_mesgul'ü yeniden yazar).
  'zz_20261228_parti_oyunlari.sql',
  // 28.12.2026 Tek Mühür: günlük en küçük tek sayı (parti_oyunlari'ndan SONRA; salon_sayilar/salon_oyunlar'ı yeniden yazar).
  'zz_20261228_tek_muhur.sql',
  // 28.12.2026 vekil avukatlık yapamaz (hukuk büroları, UYAP ve gözaltı müdafi dosyalarından SONRA; avukat_gorev_engeli'nin SON hâli burada).
  'zz_20261228_vekil_avukat.sql',
  // 28.12.2026 Satranç (tek_muhur'dan SONRA, listenin sonunda; salon_ek/sayilar/oyunlar/mesgul, kht_bos, po_girebilir ve kht_davetim'i sarar).
  'zz_20261228_satranc.sql',
  // 28.12.2026 Dama, Amiral Battı, Adam Asmaca (satranc'tan SONRA, listenin EN sonunda; lobi işlevlerinin SON hâli burada).
  'zz_20261228_ikili_oyunlar.sql',
  // 28.12.2026: altı yeni oyun (yo_*, hlk_*, osk_*). ikili_oyunlar'dan SONRA: salon_oyunlar/sayilar/ek'in son hâli, po_* yamaları. Cevapları olan içerik depoda YOK (depo herkese açık), yalnız canlıdaki yo_madde, yo_cift, yo_liste, hlk_soru tablolarında.
  'zz_20261228_alti_oyun.sql',
  // 28.12.2026: dernek başkanı üye çıkarır (dernek_merkez ve dernek_secim_tick'ten SONRA; yalnız yeni işlevler ve ekleme engeli).
  'zz_20261228_dernek_uye_cikar.sql',
  // 29.12.2026: Oyun Salonu'nda odayı kuran yanlışlıkla düşmez (alti_oyun'dan SONRA; po_girebilir_oz, po_ayril, kht_bos, stc_bos, ikm_bos'un son hâli).
  'zz_20261229_salon_oda_kuran.sql',
  // 29.12.2026: Okey ve 101 Okey (ok_*). alti_oyun'dan SONRA: yo_* ve po_* işlevlerini yerinde yamalar.
  'zz_20261229_okey.sql',
  // 29-30.12.2026: Masada yazışma (101, okey, tavla). okey'den SONRA: yo_json, po_json, kht_json ve salon_sikayet_et'i yerinde yamalar.
  'zz_20261229_masa_yazisma.sql',
  // 29.12.2026: Azınlıkta Kal (azk_*). okey'den SONRA: salon_oyunlar, salon_sayilar ve push_konuya'yı yerinde yamalar.
  'zz_20261229_azinlikta_kal.sql',
  // 29.12.2026: Yaşayan Meydan (meydan_canli) — yalnız okur, sırası önemsiz.
  'zz_20261229_meydan_canli.sql',
  'zz_20261229_meydan_3b.sql',
  // 29.12.2026: Meclis Salonu (meclis_salonu) — kanun oylarını okur, sırası önemsiz.
  'zz_20261229_meclis_salonu.sql',
  // 29.12.2026: Yılbaşı Tombalası (tmb_*). azinlikta_kal'dan SONRA, listenin EN SONUNDA: salon_oyunlar, salon_sayilar ve rozetler'i yerinde yamalar.
  'zz_20261229_yilbasi_tombala.sql',
  // 30.12.2026: Devir Teslim (dt_*, devir_*) ve Ankara Koridorları (dz_*, dizi_*). Var olan işlevleri yamalamaz; alti_oyun'dan (yo_suz, osk_*) SONRA çalışsın yeter.
  'zz_20261230_devir_teslim.sql',
  'zz_20261230_ankara_koridorlari.sql',
  // 30.12.2026: Hatıra fotoğrafı (ani_*): Anıtkabir ziyareti, Özel Defter, Meclis merdiveni. Var olan hiçbir fonksiyonu değiştirmez.
  'zz_20261230_hatira_foto.sql',
  // 30.12.2026: Çiçekçi (ck_*, cicek_*). Var olan işlevleri değiştirmez; alti_oyun (yo_suz, osk_*), devir_teslim (dt_gorev) ve hayır eserlerinden SONRA.
  'zz_20261230_cicekci.sql',
  // 30.12.2026: mağaza kampanyası (yılbaşı %25). odeme_isle ve magaza_durum'u yerinde yamalar; onlardan SONRA çalışır.
  'zz_20261230_magaza_kampanya.sql',
  // 30.12.2026: Buluşma fotoğrafları Kürsü'de (ani_* genişler). hatira_foto, karakter_magaza, gorusme ve devir_teslim'den SONRA.
  'zz_20261230_bulusma_foto.sql',
  // 30.12.2026: Çarşı (crs_*, carsi_*). Var olan işlevleri değiştirmez; cicekci'den SONRA (ck_ayni_cihaz).
  'zz_20261230_carsi.sql',
  // 30.12.2026: Öneri paketi 1. Var olan 10 işlevi yerinde yamalar (oyun_yonetim.yama); EN SONDA kalmalı.
  'zz_20261230_oneri_paketi_1.sql',
  // 31.12.2026: Öneri paketi 2 (ekonomi). Paket 1'den (oyun_yonetim.yama) SONRA. Dakikalık iş: cron "oneri-paketi".
  'zz_20261231_oneri_paketi_2.sql',
  // 31.12.2026: Öneri paketi 3 (görünüm: kasket, haki palto, parti eşyaları, duruş, dernek logosu). Karakter mağazası, parti logosu ve çiçekçiden SONRA.
  'zz_20261231_oneri_paketi_3.sql',
  // 31.12.2026: Öneri paketi 4 (devamsız vekiller, kardeş şehir, kitapta hak itirazı, bağımsız aday ofisi). Miting, pano ve kitap işlevlerini yamalar; EN SONDA kalmalı. Cron "oneri-paketi-4".
  'zz_20261231_oneri_paketi_4.sql',
  // 31.12.2026: Oyuncu önerileri 1 (Yönetime Yaz listesi). Öneri paketlerinden (oyun_yonetim.yama) SONRA. Dakikalık iş: cron "oyuncu-onerileri".
  'zz_20261231_oyuncu_onerileri_1.sql',
  'zz_20261231_oyuncu_onerileri_2.sql',
  // 31.12.2026: Parti Binası (odalar, inşaat, buluşmalar)
  'zz_20261231_parti_binasi.sql',
  // 31.12.2026: Seçim Ofisi (ofs_*). oneri_paketi_4 (bag_ofis_*), bulusma_foto ve randevu_push_tick'ten SONRA; bag_ofis_panel/ac ve ani_foto tür listesini burada genişletir.
  'zz_20261231_secim_ofisi.sql',
  // 31.12.2026: Yılbaşı Kutusu (yk_*). krk_satin_al ve krk_ozet'i yamalar; oyuncu_onerileri_1'den SONRA.
  'zz_20261231_yilbasi_kutusu.sql',
  // 31.12.2026: Parti Binası, 2. adım (8 oda)
  'zz_20261231_parti_binasi_2.sql',
  // 31.12.2026: Cumhurbaşkanlığı makam odaları ve Başdanışman (makamlar_tur_check'in son hâli burada)
  'zz_20261231_kulliye.sql',
  // 31.12.2026: Devlet Satışı (dvs_*, devlet_satis_*). Var olan işlevleri değiştirmez; öneri paketleri ve ban_pay_devir'den SONRA. Dakikalık iş: cron "devlet-satisi".
  'zz_20261231_devlet_satisi.sql',
  // 31.12.2026: Mağazanın en üstünde "Yeni gelenler" (magaza_durum'u yamalar; gorunum_ve_parti_gecmisi ve magaza_kampanya'dan SONRA).
  'zz_20261231_magaza_yeni_gelenler.sql',
  // 31.12.2026: Valilik önce teklif olarak gider (vali_teklif). vali_gorevlendir, vali_durum, vali_havuz_oto_donus_tick ve bekleyen_islerim_asil'i yamalar; öneri paketlerinden SONRA.
  'zz_20261231_vali_teklif.sql',
  // 31.12.2026: Makam odaları (yalnız okur)
  'zz_20261231_makam_odalari.sql',
  // 31.12.2026: Yılın Moderatörü oylaması (yms_*). Yılın Enleri'nden (ye_cihazlar, ye_aktife_bildir) SONRA. Dakikalık iş: zamanlayici_adim 'yilin_moderatoru'.
  'zz_20261231_yilin_moderatoru.sql',
  // 31.12.2026: Oyun Salonu şikâyetlerinde önü arkası. alti_oyun, okey ve masa_yazisma'dan SONRA: yo_hata ve mod_salon_liste'nin son hâli, yo_gonder'i yamalar.
  'zz_20261231_salon_sikayet_baglam.sql',
  'zz_20270101_sube_onizleme_merkez.sql',
  // 01.01.2027: Toplu otomatik üretim/stok, otomasyon sırası, sohbette kaldığı yer (sohbet_ac, ozel_ac). eko_otomasyon_tick'i yamalar; 161'den SONRA.
  'zz_20270101_toplu_uretim_sohbet_kaldigin.sql',
  // 01.01.2027: Yarım kalan kayda ertesi gün bir hatırlatma; cihaz_kaydet'in son hâli. zz_20261204_yeni_oyuncu_yolculuk'tan SONRA.
  'zz_20270101_kayit_hatirlatma.sql',
  // 01.01.2027: Masandaki işler (masa_isleri; yalnız okur)
  'zz_20270101_masa_isleri.sql',
  // 01.01.2027: Arabalar ve plakalar (plk_*, carsi_arac_*, carsi_plaka_*). carsi, magaza_paket2, müzayede ve öneri paketinden (yama) SONRA; m2_uygula, m2_magaza_ek ve magaza_rozetler_asil'i yamalar.
  'zz_20270101_araba_plaka.sql',
  // 01.01.2027: Ek plaka mağaza ürünleri (araba_plaka'dan SONRA; m2_uygula, odeme_isle, m2_magaza_ek ve carsi_garajim'i yamalar)
  'zz_20270101_plaka_ek_urun.sql',
  // 01.01.2027: Arabalar şimdilik kapalı (uzaktan modül 'araba'); son sırada
  'zz_20270101_araba_kapali.sql',
  // 01.01.2027: Oto galeriler gerçek oyuncuya satar (stok, sabit alış, kira, otomatik sipariş); araba_kapali'dan SONRA
  'zz_20270101_oto_bayi.sql',
  // 01.01.2027: Galeriden kiralama kapalı (kiralama şirketleri yapacak); oto_bayi'den SONRA
  'zz_20270101_araba_kira_kapali.sql', 'zz_20270101_otomotiv.sql', 'zz_20270101_parti_araba.sql',
  // 01.01.2027: Araba ve plaka fotoğrafları (ani_araba_*); parti_araba, bulusma_foto ve secim_ofisi'nden SONRA
  'zz_20270101_araba_foto.sql',
  // 01.01.2027: Hata listesinden iki düzeltme (kitap_rekabet_asil son 12 imza günü, oda_uye_esitle çakışması); yama_tek ile, ikisinden de SONRA
  'zz_20270101_hata_duzeltmeleri.sql',
  // 02.01.2027: Müzayede sergi geliri sınırı 50.000 ₺ (140 ve celal_duzeltmeler'den SONRA)
  'zz_20270102_muzayede_sergi_tavan.sql',
  // 02.01.2027: Borsada hisse fiyatı her gün 10.00'da gerçek değere doğru en çok %2 (borsa koruma ve ekonomi3 değerlemesinden SONRA)
  'zz_20270102_borsa_gunluk_degerleme.sql'];
const sql = ['-- SEÇİM SİMÜLASYONU ONLINE — üretilmiş kaynak; elle düzenlemeyin.',
  '-- Oyunu sıfırlamaz. Tek işlem, otomatik yedek ve oyuncu verisi bütünlük kontrolü.',
  '-- Canlı sunucuda uygulanmış sürümler için tekrar çalıştırmayın; bu dosya kurulum/eşitleme kaynağıdır.',
  'begin;', oku('kalicilik_bas.sql'),
  `select oyun.guncelleme_basla('${surum}', 'supabase-kurulum.sql');`,
  ...dosyalar.map(okuKosullu), oku('kalicilik_son.sql'), 'select oyun.guncelleme_bitti();',
  '-- 159: bütün fonksiyonlar yazıldıktan sonra RPC yüzeyi kapanır. Bu dosya listenin ve işlemin sonunda kalmalı.',
  oku('159_rpc_yuzey.sql'),
  'commit;', '', oku('04_zamanlayici.sql'), ''].join('\n');
fs.mkdirSync(path.join(kok, 'dist'), { recursive: true });
fs.writeFileSync(path.join(kok, 'dist/supabase-kurulum.sql'), sql);
console.log('dist/supabase-kurulum.sql', sql.split('\n').length, 'satır');
