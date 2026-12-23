-- =====================================================================
--  23.12.2026 · GAZETE SATIŞI İLAN MEYDANI'NDA
--  Ercan: "Oyuncu oyundaki gazetesini satmak istiyor ilana koyabilsin"
--  139_ilan_meydani.sql ve zz_20261202_medya_devir.sql'den SONRA; yerinde yamalar oyun.yama_tek (zz_20261223_oneriler.sql) ile.
--  - varlik = kategori = 'gazete'; ilan 1.500 ₺, 30 gün. Hemen al, teklif, karşı teklif, vitrin aynen çalışır.
--  - Rayiç = kuruluş bedeli + kasa + 3 aylık abonelik geliri. Fiyat: en az kasadaki para (en az 10.000 ₺), en çok rayicin 4 katı.
--  - Harç: yalnız satıcıdan %2 (medya devriyle aynı), Hazine'ye.
--  - Alıcı: başka gazetesi olmayacak, gazete kurma statüsü olacak, gazetesi yönetimce son 7 günde kapatılmamış olacak.
--  - İlan yayındayken sahibi kasadan para çıkaramaz (alıcı boşaltılmış kasa almasın); yazar ücretleri ve kesintiler sürer.
--  - Kasa, aboneler, yazılar, tiraj geçmişi ve köşe yazarları gazeteyle birlikte geçer.
--  Oyuncu verisini değiştirmez. Tekrar çalıştırmak güvenlidir.
-- =====================================================================
alter table oyun.ilanlar drop constraint if exists ilanlar_kategori_check;
alter table oyun.ilanlar add constraint ilanlar_kategori_check check (kategori in ('konut','isyeri','arsa','sirket','hisse','gazete'));
alter table oyun.ilanlar drop constraint if exists ilanlar_varlik_check;
alter table oyun.ilanlar add constraint ilanlar_varlik_check check (varlik in ('tapu','bolum','sirket','hisse','gazete'));

insert into oyun.ilan_ayar(kod, ad, tutar, gun, aciklama, sira)
values ('ilan_gazete', 'Satılık gazete ilanı', 1500, 30, 'Gazete ilanı 30 gün yayında kalır.', 4)
on conflict (kod) do nothing;

-- Alıcının gazete alma hakkı (alıcının kendi çağrısında; hata metni ona hitap eder).
create or replace function oyun.ilan_gazete_alici(p_alici uuid)
returns void language plpgsql stable set search_path = '' as $$
declare z timestamptz;
begin
  if exists (select 1 from oyun.oyuncu_gazeteleri g where g.sahip = p_alici and g.aktif) then
    raise exception 'Zaten bir gazeten var. Bir oyuncunun en çok bir gazetesi olabilir; yenisini almak için önce kendininkini sat.'; end if;
  perform oyun.statu_kontrol(p_alici, 'gazete_statu', 'Gazete satın almak');
  select max(k.zaman) into z from oyun.mod_kurum_kapatma k where k.sahip = p_alici and k.kurum_tur = 'gazete';
  if z is not null and z > oyun.simdi() - interval '7 days' then
    raise exception 'Önceki gazeten oyun yönetimi kararıyla kapatıldı; % tarihine kadar gazete alamazsın.',
      to_char((z + interval '7 days') at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'); end if;
end $$;
revoke all on function oyun.ilan_gazete_alici(uuid) from public, anon, authenticated;

-- İlan yayındayken sahibinin kasadan para çıkarması.
create or replace function oyun.tg_gazete_ilan_kasa()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() = old.sahip and new.sahip = old.sahip and exists (
       select 1 from oyun.ilanlar i where i.varlik = 'gazete' and i.varlik_id = old.id and i.satici = old.sahip
          and i.durum = 'yayinda' and i.bitis > oyun.simdi()) then
    raise exception 'Gazeten İlan Meydanı’nda satılıkken kasasından para çıkaramazsın. Önce ilanı kaldır.';
  end if;
  return new;
end $$;
revoke all on function oyun.tg_gazete_ilan_kasa() from public, anon, authenticated;
drop trigger if exists gazete_ilan_kasa on oyun.oyuncu_gazeteleri;
create trigger gazete_ilan_kasa before update of kasa on oyun.oyuncu_gazeteleri
  for each row when (new.kasa < old.kasa) execute function oyun.tg_gazete_ilan_kasa();

do $yama$
begin
  perform oyun.yama_tek('oyun.ilan_bant(text,bigint,numeric)'::regprocedure, 'gazete',
    array[$a$  elsif oyun.bant_acik() then$a$],
    array[$b$  elsif p_varlik = 'gazete' then
    select round(oyun.gazete_kur_ucreti() + g.kasa + 3 * g.abonelik_ucret *
             (select count(*) from oyun.gazete_abonelik ab where ab.gazete_id = g.id and ab.bitis > oyun.simdi())),
           greatest(10000, ceil(g.kasa))
      into rayic, alt from oyun.oyuncu_gazeteleri g where g.id = p_id;
    ust := round(rayic * 4);
  elsif oyun.bant_acik() then$b$], array[1]);

  perform oyun.yama_tek('oyun.ilan_tip_ad(text)'::regprocedure, 'gazete',
    array[$a$when 'hisse' then 'Şirket hissesi'$a$], array[$b$when 'hisse' then 'Şirket hissesi' when 'gazete' then 'Gazete'$b$], array[1]);

  perform oyun.yama_tek('oyun.ilan_varlik_temizle(text,bigint)'::regprocedure, 'gazete',
    array[$a$(p_varlik in ('tapu','bolum') and$a$], array[$b$(p_varlik in ('tapu','bolum','gazete') and$b$], array[1]);

  perform oyun.yama_tek('oyun.ilan_gecerli(bigint)'::regprocedure, 'gazete',
    array[$a$  elsif i.varlik = 'sirket' then$a$],
    array[$b$  elsif i.varlik = 'gazete' then
    return exists (select 1 from oyun.oyuncu_gazeteleri g where g.id = i.varlik_id and g.sahip = i.satici and g.aktif);
  elsif i.varlik = 'sirket' then$b$], array[1]);

  perform oyun.yama_tek('oyun.ilan_ozet(bigint,uuid)'::regprocedure, 'gazete',
    array[$a$  elsif i.varlik = 'sirket' then$a$],
    array[$b$  elsif i.varlik = 'gazete' then
    v_gorsel := 'gazete';
    select concat_ws(' · ', g.ad, (select count(*) from oyun.gazete_abonelik ab where ab.gazete_id = g.id and ab.bitis > v_t) || ' abone')
      into v_oz from oyun.oyuncu_gazeteleri g where g.id = i.varlik_id;
  elsif i.varlik = 'sirket' then$b$], array[1]);

  perform oyun.yama_tek('public.ilan_ver(jsonb)'::regprocedure, 'gazete',
    array[$a$v_varlik not in ('tapu','bolum','sirket','hisse')$a$,
          $a$  else
    if not oyun.uzaktan_modul_acik('sirket_pazari') then$a$,
          $a$when v_varlik = 'hisse' then 'ilan_hisse'$a$,
          $a$v_mali and v_varlik in ('sirket','hisse')$a$],
    array[$b$v_varlik not in ('tapu','bolum','sirket','hisse','gazete')$b$,
          $b$  elsif v_varlik = 'gazete' then
    perform pg_advisory_xact_lock(99871, hashtext('gazete:' || v_id::text));
    perform 1 from oyun.oyuncu_gazeteleri g where g.id = v_id and g.sahip = p.id and g.aktif for update;
    if not found then raise exception 'Bu gazete sana ait değil ya da kapalı.'; end if;
    if exists (select 1 from oyun.medya_devir d where d.tur = 'gazete' and d.kurum_id = v_id and d.durum = 'bekliyor' and d.bitis > v_t) then
      raise exception 'Bu gazete için bekleyen bir devir teklifin var. Önce onu geri çek.'; end if;
    if oyun.medya_devir_engel('gazete', v_id, p.id, null) is not null then
      raise exception '%', oyun.medya_devir_engel('gazete', v_id, p.id, null); end if;
    v_kategori := 'gazete'; v_pay := null;
  else
    if not oyun.uzaktan_modul_acik('sirket_pazari') then$b$,
          $b$when v_varlik = 'hisse' then 'ilan_hisse' when v_varlik = 'gazete' then 'ilan_gazete'$b$,
          $b$v_mali and v_varlik in ('sirket','hisse','gazete')$b$], array[1,1,1,1]);

  perform oyun.yama_tek('public.ilan_duzenle(bigint,jsonb)'::regprocedure, 'gazete',
    array[$a$i.varlik in ('sirket','hisse') then$a$], array[$b$i.varlik in ('sirket','hisse','gazete') then$b$], array[1]);

  perform oyun.yama_tek('public.ilan_teklif_ver(bigint,numeric,text)'::regprocedure, 'gazete',
    array[$a$  if oyun.iliskili(i.satici, p.id) then$a$],
    array[$b$  if i.varlik = 'gazete' then perform oyun.ilan_gazete_alici(p.id); end if;
  if oyun.iliskili(i.satici, p.id) then$b$], array[1]);

  perform oyun.yama_tek('public.ilan_hemen_al(bigint,numeric)'::regprocedure, 'gazete',
    array[$a$  return oyun.ilan_devret($a$],
    array[$b$  if i.varlik = 'gazete' and i.satici <> p.id then perform oyun.ilan_gazete_alici(p.id); end if;
  return oyun.ilan_devret($b$], array[1]);

  perform oyun.yama_tek('oyun.ilan_devret(bigint,uuid,numeric,numeric,bigint)'::regprocedure, 'gazete',
    array[$a$v_harc_s := v_harc_a;$a$,
          $a$  else
    if not oyun.uzaktan_modul_acik('sirket_pazari') then$a$,
          $a$then ' (satıcı %2 tapu harcı düşüldü)'$a$,
          $a$  elsif i.varlik = 'hisse' then
    if v_pay = i.pay then$a$],
    array[$b$v_harc_s := case when i.varlik = 'gazete' then round(p_bedel * 0.02) else v_harc_a end;$b$,
          $b$  elsif i.varlik = 'gazete' then
    perform pg_advisory_xact_lock(99871, hashtext('gazete:' || i.varlik_id::text));
    perform 1 from oyun.oyuncu_gazeteleri g where g.id = i.varlik_id for update;
    if oyun.medya_devir_engel('gazete', i.varlik_id, i.satici, p_alici) is not null then
      raise exception '%', oyun.medya_devir_engel('gazete', i.varlik_id, i.satici, p_alici); end if;
    if (select g.kasa from oyun.oyuncu_gazeteleri g where g.id = i.varlik_id) > p_bedel then
      raise exception 'Gazetenin kasasındaki para bu bedeli geçti; satış yapılamadı. Satıcının ilan fiyatını yükseltmesi gerekiyor.'; end if;
  else
    if not oyun.uzaktan_modul_acik('sirket_pazari') then$b$,
          $b$then case when i.varlik = 'gazete' then ' (%2 devir harcı düşüldü)' else ' (satıcı %2 tapu harcı düşüldü)' end$b$,
          $b$  elsif i.varlik = 'gazete' then
    update oyun.oyuncu_gazeteleri set sahip = p_alici where id = i.varlik_id;
    insert into oyun.gazete_hareket(gazete_id, zaman, tutar, tur, aciklama)
      values (i.varlik_id, v_t, 0, 'devir', format('Gazete %s tarafından %s adlı oyuncuya satıldı', v_satici_kad, v_alici_kad));
    insert into oyun.ticaret_devir_kayit(tur, varlik_id, satici, alici, bedel, pay, zaman, aciklama)
      select 'medya_gazete', g.id, i.satici, p_alici, p_bedel, 100, v_t,
             format('İlan Meydanı #%s: %s gazetesi satıldı', oyun.ilan_no(i.id), g.ad) from oyun.oyuncu_gazeteleri g where g.id = i.varlik_id;
    perform oyun.olay('basin', format('Basında el değiştirme: “%s” gazetesinin yeni sahibi %s oldu.', g.ad, oyun.kad(p_alici)), null, null, v_t)
       from oyun.oyuncu_gazeteleri g where g.id = i.varlik_id;
  elsif i.varlik = 'hisse' then
    if v_pay = i.pay then$b$], array[1,1,1,1]);

  perform oyun.yama_tek('public.ilan_detay(bigint)'::regprocedure, 'gazete',
    array[$a$  else
    select * into s from oyun.sirketler where id = i.varlik_id;$a$,
          $a$when i.varlik in ('tapu','bolum') then 2 else v_damga end$a$],
    array[$b$  elsif i.varlik = 'gazete' then
    select jsonb_build_array(
        jsonb_build_array('Gazete', g.ad),
        jsonb_build_array('Kuruluş', oyun.ilan_tarih(g.kurulus)),
        jsonb_build_array('Abone', (select count(*) from oyun.gazete_abonelik ab where ab.gazete_id = g.id and ab.bitis > v_t) || ' kişi'),
        jsonb_build_array('Aylık abonelik', case when g.abonelik_ucret > 0 then oyun.tl(g.abonelik_ucret) || ' ₺' else 'Ücretsiz' end),
        jsonb_build_array('Geçen hafta', coalesce((select case when tj.tiraj > 0 then oyun.tl(tj.tiraj) || ' tiraj' || coalesce(', ' || tj.sira || '. sıra', '') end
           from oyun.gazete_tiraj tj where tj.gazete_id = g.id order by tj.hafta desc limit 1), 'Tiraj yok')),
        jsonb_build_array('Haftalık birincilik', (select count(*) from oyun.gazete_tiraj tj where tj.gazete_id = g.id and tj.sira = 1 and tj.tiraj > 0) || ' kez'),
        jsonb_build_array('Yayımlanan yazı', (select count(*) from oyun.gazete_yayinlari gy where gy.gazete_id = g.id)::text),
        jsonb_build_array('Köşe yazarı', (select count(*) from oyun.gazete_yazarlar yz where yz.gazete_id = g.id and yz.aktif) || ' kişi'),
        jsonb_build_array('Kasa', case when i.mali_goster or v_benim or p.yonetici then oyun.tl(g.kasa) || ' ₺' else 'Satıcı paylaşmadı' end))
      into v_bilgi from oyun.oyuncu_gazeteleri g where g.id = i.varlik_id;
  else
    select * into s from oyun.sirketler where id = i.varlik_id;$b$,
          $b$when i.varlik in ('tapu','bolum','gazete') then 2 else v_damga end$b$], array[1,1]);

  perform oyun.yama_tek('public.ilan_meydani(jsonb)'::regprocedure, 'gazete',
    array[$a$array['konut','isyeri','arsa','sirket','hisse']$a$,
          $a$      'acil',   count(*) filter$a$,
          $a$s.id = i.varlik_id and s.ad ilike v_desen))$a$],
    array[$b$array['konut','isyeri','arsa','sirket','hisse','gazete']$b$,
          $b$      'gazete', count(*) filter (where i.kategori = 'gazete'),
      'acil',   count(*) filter$b$,
          $b$s.id = i.varlik_id and s.ad ilike v_desen)
            or exists (select 1 from oyun.oyuncu_gazeteleri gz where i.varlik = 'gazete' and gz.id = i.varlik_id and gz.ad ilike v_desen))$b$], array[1,1,1]);

  perform oyun.yama_tek('public.ilan_varliklarim()'::regprocedure, 'gazete',
    array[$a$    'aktif', (select count(*)$a$],
    array[$b$    'gazeteler', coalesce((select jsonb_agg(jsonb_build_object('id', g.id, 'ad', g.ad, 'kasa', round(g.kasa),
        'abone', (select count(*) from oyun.gazete_abonelik ab where ab.gazete_id = g.id and ab.bitis > v_t),
        'rayic', b.rayic, 'alt', b.alt, 'ust', b.ust, 'engel', oyun.medya_devir_engel('gazete', g.id, p.id, null),
        'ilanda', exists (select 1 from oyun.ilanlar i where i.varlik = 'gazete' and i.varlik_id = g.id and i.durum = 'yayinda')))
      from oyun.oyuncu_gazeteleri g cross join lateral oyun.ilan_bant('gazete', g.id, null) b
      where g.sahip = p.id and g.aktif), '[]'::jsonb),
    'aktif', (select count(*)$b$], array[1]);

  -- Gazete sayfası: satılıksa ilan numarası ve fiyatı herkese görünür.
  perform oyun.yama_tek('public.gazete_detay(bigint)'::regprocedure, 'gazete_satilik',
    array[$a$    'sahibim', g.sahip = p.id,$a$],
    array[$b$    'sahibim', g.sahip = p.id,
    'satilik', (select jsonb_build_object('id', i.id, 'fiyat', i.fiyat) /*gazete_satilik*/ from oyun.ilanlar i
                 where i.varlik = 'gazete' and i.varlik_id = g.id and i.satici = g.sahip and i.durum = 'yayinda' and i.bitis > t),$b$], array[1]);
end $yama$;
