-- 02.12.2026 · YENİ OYUNCU YOL TARİFİ (yalnız metinler ve bir tanıtım koşulu; tablo, oyuncu verisi ve RPC imzası değişmez)
-- Sorun (Ercan): "Oyuncular neyin nerede olduğunu bulamıyor, anlamadan bırakıyor."
-- Ölçüm (30.11–01.12 kayıtları, 293 hesap): %75 yalnız 1 gün oynadı; partiye katılan %38; ek işe başlayanların yarısı ücretini almadı.
-- Telefonlardaki mevcut uygulama bu metinleri sunucudan okur; mağaza güncellemesi beklemeden geçerlidir.
--   1) İlk adımların açıklamaları artık "nerede / nasıl" sorusunu cevaplar (yol tarifi).
--   2) "Yeni ekonomi düzeni" tanıtımı 31.10'daki geçişi anlatır; o tarihten sonra açılan hesap eski düzeni hiç görmedi.
--      Yeni oyuncunun ilk dakikasında açılan bu pencere (servet vergisi dilimleri) artık o hesaplara gösterilmez.
--   3) Karşılama kartları: yalnız varsayılan metin duruyorsa (yönetici portalından değiştirilmediyse) yol tarifli metne geçer.

create or replace function oyun.rehber_durum(p oyun.profiller, t timestamptz)
returns jsonb language plpgsql stable security definer set search_path to '' as $function$
declare d jsonb := oyun.ilk_uc_gorev(p); u text; ek boolean; anket boolean; oy boolean; adimlar jsonb;
begin
  u := coalesce(oyun.uyari(p, t), oyun.ilk_uc_gorev_engel(p));
  ek := exists (select 1 from oyun.ek_is_kayit k where k.user_id = p.id and k.odendi_at is not null);
  anket := exists (select 1 from oyun.haftalik_anket_oy a where a.user_id = p.id);
  oy := exists (select 1 from oyun.oylar o where o.secmen = p.id);
  adimlar := jsonb_build_array(
    jsonb_build_object('kod','maas','ad','İlk maaşını topla','tamam',(d->>'maas')::boolean,'cekirdek',true,
      'neden','Nerede: Gündem''in en üstündeki Maaş kumbarası kartında Topla''ya bas. Her gün topla: para ve +1 kıdem kazanırsın. Kıdem; oy, adaylık ve kuruluş haklarını açar.'),
    jsonb_build_object('kod','kimlik','ad','Portreni ve kısa biyografini hazırla','tamam',(d->>'kimlik')::boolean,'cekirdek',true,
      'neden','Nerede: alt menüde ortadaki Menü › Profilim › Portre ve biyografi. Diğer oyuncular seni böyle tanır; ilk oyunu kullanmak için gerekir.'),
    jsonb_build_object('kod','sohbet','ad','İl kahvesinde kendini tanıt','tamam',(d->>'kahve')::boolean,'cekirdek',true,
      'neden','Nerede: alt menüde Sohbet › İl kahvesi. Bir selam yaz; ilindeki oyuncularla tanış. İlk oy hakkı için son başlangıç görevi.'),
    -- 02.12.2026 (Ercan): partiye katılmak ZORUNLU değil, oyuncu bağımsız kalabilir. Adım "partileri incele"dir;
    -- Partiler ekranını açmak (ipucu kaydı) ya da bir partiye katılmak tamamlar. Başlangıç ödülü için şart değildir.
    jsonb_build_object('kod','parti','ad','Partileri incele (istersen katıl)',
      'tamam', p.parti_id is not null or coalesce(p.rehber->'ipucu', '[]'::jsonb) ?| array['parti','parti_bakti'],'cekirdek',false,
      'neden','Zorunlu değil; bağımsız da kalabilirsin. Nerede: alt menüde ortadaki Menü › Partiler. Partilerin ideolojisine bak; katılmak istersen partinin sayfasındaki "Partiye katıl" düğmesine bas. Ücretsiz, sonra değiştirebilirsin.'),
    jsonb_build_object('kod','ek_is','ad','İlk ek işini tamamla','tamam',ek,'cekirdek',true,
      'neden','Nerede: Gündem''de kumbaranın altındaki Ek İşler. Bir iş seç ve başlat; süre dolunca aynı ekrana dönüp ücretini al (almadan para gelmez). Günde 5 hak, 00.00''da yenilenir.'),
    jsonb_build_object('kod','anket','ad','Haftalık siyasi ankete katıl','tamam',anket,'cekirdek',true,
      'neden','Nerede: Git düğmesi doğrudan açar. Her hafta hangi partiyi desteklediğini söyle; sonuçlar herkese açık yayınlanır.'),
    jsonb_build_object('kod','oy','ad','İlk oyunu kullan','tamam',oy,'cekirdek',false,'not',u,
      'neden','Nerede: sandık açıkken Gündem''in üstündeki seçim kartı. Seçim takvimi ve sonuçlar da orada. Ödül için şart değil; ilk seçimini kaçırma.'));
  return jsonb_build_object('adimlar', adimlar, 'engel', u, 'oy_gorevleri', d,
    'cekirdek_bitti', not exists (select 1 from jsonb_array_elements(adimlar) x where (x->>'cekirdek')::boolean and not (x->>'tamam')::boolean),
    'bitti', not exists (select 1 from jsonb_array_elements(adimlar) x where not (x->>'tamam')::boolean));
end $function$;

select oyun._yama('public.vergi_rehberi()',
  $a$'tanitim', exists(select 1 from oyun.tanitim_okundu o where o.user_id = p.id and o.anahtar = 'ekonomik_denge_1')$a$,
  $b$'tanitim', /*yb_tanitim*/ (p.olusturma >= timestamptz '2026-11-01 00:00:00+03' or exists(select 1 from oyun.tanitim_okundu o where o.user_id = p.id and o.anahtar = 'ekonomik_denge_1'))$b$,
  '/*yb_tanitim*/', true);

update oyun.uygulama_ayar set deger = to_jsonb('Türkiye''yi oyuncular yönetiyor | Burada bot yok. Cumhurbaşkanından belediye başkanına her makamda gerçek bir oyuncu oturuyor. Sen de aday olabilirsin; istersen siyasete girmeden şirket kurup iş insanı da olabilirsin.'::text)
 where anahtar = 'rehber_kart_1' and deger #>> '{}' like 'Türkiye''yi oyuncular yönetiyor | Burada bot yok.%Sen de o koltuklardan birine aday olabilirsin.';
update oyun.uygulama_ayar set deger = to_jsonb('Para ve kıdem nasıl kazanılır? | Gündem''in en üstündeki kumbaradan her gün maaşını topla (+1 kıdem). Hemen altındaki Ek İşler''den günde 5 iş yap. Kıdem arttıkça maaşın yükselir; şirket ve parti kurma hakları açılır.'::text)
 where anahtar = 'rehber_kart_2' and deger #>> '{}' like 'Para ve kıdem nasıl kazanılır? | Her gün maaşını topla (+1 kıdem), günde 5 ek iş yap%';
update oyun.uygulama_ayar set deger = to_jsonb('Her ay seçim var | Belediye seçimi, kurultay ve genel seçim her ay döner: önce adaylık, sonra ön seçim, sonra sandık. Seçim takvimi, oy pusulası ve sonuçlar Gündem''in en üstündedir.'::text)
 where anahtar = 'rehber_kart_3' and deger #>> '{}' like 'Her ay seçim var | Belediye seçimi, kurultay ve genel seçim her ay döner. Önce adaylık başvurusu%';
update oyun.uygulama_ayar set deger = to_jsonb('Neyi nerede bulurum? | Alt menüde Gündem, Devlet, Menü, Ekonomi ve Sohbet var. Ortadaki Menü bütün bölümleri açar; üstündeki arama kutusuna "parti" ya da "şirket" yaz, seni oraya götürür. İlk hedefin: Gündem''deki "İlk adımların" listesi.'::text)
 where anahtar = 'rehber_kart_4' and deger #>> '{}' like 'İlk hedefin | Gündem''deki "İlk adımların" listesini bitir%';
