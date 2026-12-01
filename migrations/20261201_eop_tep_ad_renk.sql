-- 01.12.2026 — Yönetim kararı (tek seferlik veri işlemi; supabase-kurulum.sql'e GİRMEZ)
-- Ercan: "Emek ve Özgürlük Partisinin ismini ve rengini değiştir; ismi Toplumsal Eşitlik Partisi, kısaltması TEP olacak,
-- rengi gerçek hayattaki HDP'yi çağrıştırmayan güzel, şık bir renk."
-- Eski: Emek ve Özgürlük Partisi (EÖP) · #6a1b9a (mor)  →  Yeni: Toplumsal Eşitlik Partisi (TEP) · #b8336a (ahududu / gül kurusu)
-- Renk denetimi: parlaklık 0,136 (beyaz yazıyla 5,6:1 kontrast), en yakın parti rengine (CYP) uzaklık 68 (> 60 sınırı).
-- son_ad_degis yazılmaz: yönetim değişikliği üyelerin ileride açacağı ad/renk oylamasına bekleme süresi doğurmaz.
do $$
declare t timestamptz := oyun.simdi(); pa oyun.partiler;
begin
  select * into pa from oyun.partiler where id = 5 and kisa = 'EÖP' and not kapali for update;
  if pa.id is null then raise notice 'EÖP bulunamadı ya da zaten değişti; işlem yapılmadı.'; return; end if;
  insert into oyun.parti_ad_gecmis(parti_id, eski_ad, eski_kisa, yeni_ad, yeni_kisa, degistiren, zaman)
  values (pa.id, pa.ad, pa.kisa, 'Toplumsal Eşitlik Partisi', 'TEP', null, t);
  insert into oyun.parti_renk_gecmis(parti_id, eski_renk, yeni_renk, degistiren, kaynak, zaman)
  values (pa.id, pa.renk, '#b8336a', null, 'yonetim', t);
  update oyun.partiler set ad = 'Toplumsal Eşitlik Partisi', kisa = 'TEP', renk = '#b8336a' where id = pa.id;
  insert into oyun.bildirimler(user_id, zaman, metin)
  select id, t, 'Oyun yönetiminin kararıyla partimizin adı Toplumsal Eşitlik Partisi (TEP), rengi de yeni kurumsal rengimiz olarak güncellendi. Üyelik, makam, kasa ve geçmişte hiçbir değişiklik yok.'
    from oyun.profiller where parti_id = pa.id;
  perform oyun.olay('parti', 'Emek ve Özgürlük Partisi (EÖP), adını Toplumsal Eşitlik Partisi (TEP) olarak değiştirdi ve yeni rengini belirledi.', null, pa.id, t);
  begin
    perform oyun.ajans_yayinla('parti-ad-eop-tep-20261201', 'siyaset',
      'Emek ve Özgürlük Partisi artık Toplumsal Eşitlik Partisi (TEP)',
      'EÖP''nin adı Toplumsal Eşitlik Partisi, kısaltması TEP oldu; parti yeni kurumsal rengiyle yoluna devam ediyor.',
      'Partinin üyeleri, milletvekilleri, kasası ve geçmişi aynen korunuyor. Değişiklik oyun yönetiminin kararıyla yapıldı.', 70, pa.id, null, t);
  exception when others then null; end;
  perform oyun.unvan_yenile();
end $$;
