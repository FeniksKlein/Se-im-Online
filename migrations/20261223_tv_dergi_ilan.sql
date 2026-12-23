-- =====================================================================
--  23.12.2026 · TV KANALI VE KARİKATÜR DERGİSİ SATIŞI İLAN MEYDANI'NDA
--  Ercan: "Onları da koymayı ekle" (gazete satışından sonra TV ve dergi)
--  zz_20261223_gazete_ilan.sql'den SONRA; yerinde yamalar oyun.yama_tek ile.
--  - varlik = kategori = 'tv' | 'dergi'. İlan: TV 2.000 ₺, dergi 1.000 ₺, 30 gün. Satıcıdan %2 devir harcı.
--  - TV tahmini değeri: lisans 250.000 + kasa + takipçi × 1.000 + son 30 günün reklam geliri × 3.
--    Dergi: kuruluş bedeli + satış sayacı (dergi kasası çekilemez, yalnız sayaçtır).
--  - Fiyat: en az kasa (ve 10.000 ₺), en çok tahmini değerin 4 katı.
--  - Canlı yayın sürerken satış tamamlanmaz (ilan verilebilir). İlandayken TV sahibi kasadan para çekemez, ödül koyamaz.
--  - TV devrinde eski sahibin planlı programlarını yeni sahip sunar; yeni sahip kanalın sunucusuysa sözleşmesi biter.
--  Oyuncu verisini değiştirmez. Tekrar çalıştırmak güvenlidir.
-- =====================================================================
alter table oyun.ilanlar drop constraint if exists ilanlar_kategori_check;
alter table oyun.ilanlar add constraint ilanlar_kategori_check check (kategori in ('konut','isyeri','arsa','sirket','hisse','gazete','tv','dergi'));
alter table oyun.ilanlar drop constraint if exists ilanlar_varlik_check;
alter table oyun.ilanlar add constraint ilanlar_varlik_check check (varlik in ('tapu','bolum','sirket','hisse','gazete','tv','dergi'));

insert into oyun.ilan_ayar(kod, ad, tutar, gun, aciklama, sira) values
  ('ilan_tv', 'Satılık TV kanalı ilanı', 2000, 30, 'TV kanalı ilanı 30 gün yayında kalır.', 5),
  ('ilan_dergi', 'Satılık dergi ilanı', 1000, 30, 'Karikatür dergisi ilanı 30 gün yayında kalır.', 6)
on conflict (kod) do nothing;

create or replace function oyun.ilan_medya_alici(p_tur text, p_alici uuid)
returns void language plpgsql stable set search_path = '' as $$
declare z timestamptz;
begin
  if p_tur = 'tv' then
    if exists (select 1 from oyun.tv_kanal k where k.sahip = p_alici and k.aktif) then
      raise exception 'Zaten bir TV kanalın var. Bir oyuncunun en çok bir kanalı olabilir; yenisini almak için önce kendininkini sat.'; end if;
  elsif p_tur = 'dergi' then
    if exists (select 1 from oyun.karikatur_dergi d where d.sahip = p_alici and d.aktif) then
      raise exception 'Zaten bir dergin var. Bir oyuncunun en çok bir dergisi olabilir; yenisini almak için önce kendininkini sat.'; end if;
    select max(k.zaman) into z from oyun.mod_kurum_kapatma k where k.sahip = p_alici and k.kurum_tur = 'dergi';
    if z is not null and z > oyun.simdi() - interval '7 days' then
      raise exception 'Önceki dergin oyun yönetimi kararıyla kapatıldı; % tarihine kadar dergi alamazsın.',
        to_char((z + interval '7 days') at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'); end if;
  end if;
end $$;
revoke all on function oyun.ilan_medya_alici(text, uuid) from public, anon, authenticated;

create or replace function oyun.ilan_tv_kasa_kilit(p_kanal bigint)
returns void language plpgsql stable set search_path = '' as $$
begin
  if exists (select 1 from oyun.ilanlar i join oyun.tv_kanal k on k.id = i.varlik_id and k.sahip = i.satici
              where i.varlik = 'tv' and i.varlik_id = p_kanal and i.durum = 'yayinda' and i.bitis > oyun.simdi()) then
    raise exception 'Kanalın İlan Meydanı’nda satılıkken kasasından para çıkaramazsın. Önce ilanı kaldır.'; end if;
end $$;
revoke all on function oyun.ilan_tv_kasa_kilit(bigint) from public, anon, authenticated;

do $yama$
begin
  -- Canlı yayın denetimi hiç çalışmıyordu (süren programın durumu 'canli'); ayrıca yalnız devir anında bakılır.
  perform oyun.yama_tek('oyun.medya_devir_engel(text,bigint,uuid,uuid)'::regprocedure, '''canli''',
    array[$a$if p_tur = 'tv' and exists (select 1 from oyun.tv_program pr where pr.kanal_id = p_id and pr.durum = 'planli'$a$, $a$Yayın bitince devredebilirsin.$a$],
    array[$b$if p_tur = 'tv' and p_alici is not null and exists (select 1 from oyun.tv_program pr where pr.kanal_id = p_id and pr.durum in ('canli','planli')$b$, $b$Yayın bitince satış ya da devir yapılabilir.$b$], array[1,1]);

  perform oyun.yama_tek('oyun.ilan_bant(text,bigint,numeric)'::regprocedure, '''tv''',
    array[$a$  elsif p_varlik = 'gazete' then$a$],
    array[$b$  elsif p_varlik = 'tv' then
    select round(250000 + k.kasa + 1000 * (select count(*) from oyun.tv_takip tt where tt.kanal_id = k.id)
             + 3 * coalesce((select sum(h.tutar) from oyun.tv_hareket h where h.kanal_id = k.id and h.tur = 'reklam' and h.tutar > 0
                              and h.zaman > oyun.simdi() - interval '30 days'), 0)),
           greatest(10000, ceil(k.kasa))
      into rayic, alt from oyun.tv_kanal k where k.id = p_id;
    ust := round(rayic * 4);
  elsif p_varlik = 'dergi' then
    select round(oyun.gazete_kur_ucreti() + d.kasa), 10000 into rayic, alt from oyun.karikatur_dergi d where d.id = p_id;
    ust := round(rayic * 4);
  elsif p_varlik = 'gazete' then$b$], array[1]);

  perform oyun.yama_tek('oyun.ilan_tip_ad(text)'::regprocedure, '''tv''',
    array[$a$when 'gazete' then 'Gazete'$a$], array[$b$when 'gazete' then 'Gazete' when 'tv' then 'TV kanalı' when 'dergi' then 'Karikatür dergisi'$b$], array[1]);

  perform oyun.yama_tek('oyun.ilan_varlik_temizle(text,bigint)'::regprocedure, '''tv''',
    array[$a$(p_varlik in ('tapu','bolum','gazete') and$a$], array[$b$(p_varlik in ('tapu','bolum','gazete','tv','dergi') and$b$], array[1]);

  perform oyun.yama_tek('oyun.ilan_gecerli(bigint)'::regprocedure, '''tv''',
    array[$a$  elsif i.varlik = 'gazete' then$a$],
    array[$b$  elsif i.varlik in ('tv','dergi') then
    return exists (select 1 from oyun.medya_kurum(i.varlik, i.varlik_id) mk where mk.sahip = i.satici and mk.aktif);
  elsif i.varlik = 'gazete' then$b$], array[1]);

  perform oyun.yama_tek('oyun.ilan_ozet(bigint,uuid)'::regprocedure, '''tv''',
    array[$a$  elsif i.varlik = 'gazete' then$a$],
    array[$b$  elsif i.varlik = 'tv' then
    v_gorsel := 'tv';
    select concat_ws(' · ', k.ad, (select count(*) from oyun.tv_takip tt where tt.kanal_id = k.id) || ' takipçi')
      into v_oz from oyun.tv_kanal k where k.id = i.varlik_id;
  elsif i.varlik = 'dergi' then
    v_gorsel := 'dergi';
    select concat_ws(' · ', d.ad, (select count(*) from oyun.karikatur_sayi ks where ks.dergi_id = d.id) || ' sayı')
      into v_oz from oyun.karikatur_dergi d where d.id = i.varlik_id;
  elsif i.varlik = 'gazete' then$b$], array[1]);

  perform oyun.yama_tek('public.ilan_ver(jsonb)'::regprocedure, '''tv''',
    array[$a$v_varlik not in ('tapu','bolum','sirket','hisse','gazete')$a$,
          $a$  elsif v_varlik = 'gazete' then$a$,
          $a$when v_varlik = 'gazete' then 'ilan_gazete'$a$,
          $a$v_mali and v_varlik in ('sirket','hisse','gazete')$a$],
    array[$b$v_varlik not in ('tapu','bolum','sirket','hisse','gazete','tv','dergi')$b$,
          $b$  elsif v_varlik in ('tv','dergi') then
    perform pg_advisory_xact_lock(99871, hashtext(v_varlik || ':' || v_id::text));
    if not exists (select 1 from oyun.medya_kurum(v_varlik, v_id) mk where mk.sahip = p.id and mk.aktif) then
      raise exception '%', case v_varlik when 'tv' then 'Bu kanal sana ait değil ya da kapalı.' else 'Bu dergi sana ait değil ya da kapalı.' end; end if;
    if exists (select 1 from oyun.medya_devir d where d.tur = v_varlik and d.kurum_id = v_id and d.durum = 'bekliyor' and d.bitis > v_t) then
      raise exception 'Bunun için bekleyen bir devir teklifin var. Önce onu geri çek.'; end if;
    if oyun.medya_devir_engel(v_varlik, v_id, p.id, null) is not null then
      raise exception '%', oyun.medya_devir_engel(v_varlik, v_id, p.id, null); end if;
    v_kategori := v_varlik; v_pay := null;
  elsif v_varlik = 'gazete' then$b$,
          $b$when v_varlik = 'gazete' then 'ilan_gazete' when v_varlik = 'tv' then 'ilan_tv' when v_varlik = 'dergi' then 'ilan_dergi'$b$,
          $b$v_mali and v_varlik in ('sirket','hisse','gazete','tv')$b$], array[1,1,1,1]);

  perform oyun.yama_tek('public.ilan_duzenle(bigint,jsonb)'::regprocedure, '''tv''',
    array[$a$i.varlik in ('sirket','hisse','gazete') then$a$], array[$b$i.varlik in ('sirket','hisse','gazete','tv') then$b$], array[1]);

  perform oyun.yama_tek('public.ilan_teklif_ver(bigint,numeric,text)'::regprocedure, '''tv''',
    array[$a$  if i.varlik = 'gazete' then perform$a$],
    array[$b$  if i.varlik in ('tv','dergi') then perform oyun.ilan_medya_alici(i.varlik, p.id); end if;
  if i.varlik = 'gazete' then perform$b$], array[1]);

  perform oyun.yama_tek('public.ilan_hemen_al(bigint,numeric)'::regprocedure, '''tv''',
    array[$a$  if i.varlik = 'gazete' and$a$],
    array[$b$  if i.varlik in ('tv','dergi') and i.satici <> p.id then perform oyun.ilan_medya_alici(i.varlik, p.id); end if;
  if i.varlik = 'gazete' and$b$], array[1]);

  perform oyun.yama_tek('oyun.ilan_devret(bigint,uuid,numeric,numeric,bigint)'::regprocedure, '''tv''',
    array[$a$v_harc_s := case when i.varlik = 'gazete' then$a$,
          $a$  elsif i.varlik = 'gazete' then
    perform pg_advisory_xact_lock($a$,
          $a$then case when i.varlik = 'gazete' then ' (%2 devir$a$,
          $a$  elsif i.varlik = 'gazete' then
    update oyun.oyuncu_gazeteleri$a$],
    array[$b$v_harc_s := case when i.varlik in ('gazete','tv','dergi') then$b$,
          $b$  elsif i.varlik in ('tv','dergi') then
    perform pg_advisory_xact_lock(99871, hashtext(i.varlik || ':' || i.varlik_id::text));
    if i.varlik = 'tv' then perform 1 from oyun.tv_kanal k where k.id = i.varlik_id for update;
    else perform 1 from oyun.karikatur_dergi d where d.id = i.varlik_id for update; end if;
    if oyun.medya_devir_engel(i.varlik, i.varlik_id, i.satici, p_alici) is not null then
      raise exception '%', oyun.medya_devir_engel(i.varlik, i.varlik_id, i.satici, p_alici); end if;
    if (select mk.kasa from oyun.medya_kurum(i.varlik, i.varlik_id) mk) > p_bedel then
      raise exception 'Kasadaki para bu bedeli geçti; satış yapılamadı. Satıcının ilan fiyatını yükseltmesi gerekiyor.'; end if;
  elsif i.varlik = 'gazete' then
    perform pg_advisory_xact_lock($b$,
          $b$then case when i.varlik in ('gazete','tv','dergi') then ' (%2 devir$b$,
          $b$  elsif i.varlik in ('tv','dergi') then
    if i.varlik = 'tv' then
      update oyun.tv_kanal set sahip = p_alici where id = i.varlik_id;
      update oyun.tv_sunucu set durum = 'ayrildi', bitis = v_t where kanal_id = i.varlik_id and user_id = p_alici and durum in ('teklif','aktif');
      update oyun.tv_program set sunucu = p_alici where kanal_id = i.varlik_id and durum = 'planli' and sunucu = i.satici;
      insert into oyun.tv_hareket(kanal_id, zaman, tutar, tur, aciklama)
        values (i.varlik_id, v_t, 0, 'devir', format('Kanal %s tarafından %s adlı oyuncuya satıldı', v_satici_kad, v_alici_kad));
    else
      update oyun.karikatur_dergi set sahip = p_alici where id = i.varlik_id;
    end if;
    insert into oyun.ticaret_devir_kayit(tur, varlik_id, satici, alici, bedel, pay, zaman, aciklama)
      select 'medya_' || i.varlik, i.varlik_id, i.satici, p_alici, p_bedel, 100, v_t,
             format('İlan Meydanı #%s: %s (%s) satıldı', oyun.ilan_no(i.id), mk.ad, oyun.medya_tur_ad(i.varlik)) from oyun.medya_kurum(i.varlik, i.varlik_id) mk;
    perform oyun.olay('basin', format('Medyada el değiştirme: “%s” adlı %s yeni sahibi %s oldu.', mk.ad,
              case i.varlik when 'tv' then 'TV kanalının' else 'karikatür dergisinin' end, oyun.kad(p_alici)), null, null, v_t)
       from oyun.medya_kurum(i.varlik, i.varlik_id) mk;
  elsif i.varlik = 'gazete' then
    update oyun.oyuncu_gazeteleri$b$], array[1,1,1,1]);

  perform oyun.yama_tek('public.ilan_detay(bigint)'::regprocedure, '''tv''',
    array[$a$  elsif i.varlik = 'gazete' then$a$,
          $a$when i.varlik in ('tapu','bolum','gazete') then 2$a$],
    array[$b$  elsif i.varlik = 'tv' then
    select jsonb_build_array(
        jsonb_build_array('Kanal', k.ad),
        jsonb_build_array('Kuruluş', oyun.ilan_tarih(k.kurulus)),
        jsonb_build_array('Seviye', oyun.tv_seviye(k.id)->>'ad'),
        jsonb_build_array('Takipçi', (select count(*) from oyun.tv_takip tt where tt.kanal_id = k.id) || ' kişi'),
        jsonb_build_array('Son 7 gün izlenme', oyun.tl((select coalesce(sum(tp1.izleyici), 0) from oyun.tv_program tp1 where tp1.kanal_id = k.id and tp1.durum = 'bitti'
           and coalesce(tp1.gercek_bit, tp1.bit) > v_t - interval '7 days'))),
        jsonb_build_array('Yayımlanan program', (select count(*) from oyun.tv_program tp2 where tp2.kanal_id = k.id and tp2.durum = 'bitti')::text),
        jsonb_build_array('Son 30 gün reklam geliri', oyun.tl((select coalesce(sum(h.tutar), 0) from oyun.tv_hareket h where h.kanal_id = k.id and h.tur = 'reklam'
           and h.zaman > v_t - interval '30 days')) || ' ₺'),
        jsonb_build_array('Sunucular', (select count(*) || ' kişi' || case when count(*) > 0 then ', günlük ' || oyun.tl(sum(ts.gunluk_ucret)) || ' ₺' else '' end
           from oyun.tv_sunucu ts where ts.kanal_id = k.id and ts.durum = 'aktif')),
        jsonb_build_array('Kasa', case when i.mali_goster or v_benim or p.yonetici then oyun.tl(k.kasa) || ' ₺' else 'Satıcı paylaşmadı' end))
      into v_bilgi from oyun.tv_kanal k where k.id = i.varlik_id;
  elsif i.varlik = 'dergi' then
    select jsonb_build_array(
        jsonb_build_array('Dergi', d.ad),
        jsonb_build_array('Kuruluş', oyun.ilan_tarih(d.kurulus)),
        jsonb_build_array('Yayımlanan sayı', (select count(*) from oyun.karikatur_sayi ks where ks.dergi_id = d.id)::text),
        jsonb_build_array('Satılan nüsha', oyun.tl((select coalesce(sum(ks.satis), 0) from oyun.karikatur_sayi ks where ks.dergi_id = d.id))),
        jsonb_build_array('Toplam satış', oyun.tl(d.kasa) || ' ₺'),
        jsonb_build_array('Son sayı', coalesce((select oyun.ilan_tarih(max(ks.yayin)) from oyun.karikatur_sayi ks where ks.dergi_id = d.id), 'Henüz yok')))
      into v_bilgi from oyun.karikatur_dergi d where d.id = i.varlik_id;
  elsif i.varlik = 'gazete' then$b$,
          $b$when i.varlik in ('tapu','bolum','gazete','tv','dergi') then 2$b$], array[1,1]);

  perform oyun.yama_tek('public.ilan_meydani(jsonb)'::regprocedure, '''tv''',
    array[$a$array['konut','isyeri','arsa','sirket','hisse','gazete']$a$,
          $a$      'gazete', count(*) filter (where i.kategori = 'gazete'),$a$,
          $a$            or exists (select 1 from oyun.oyuncu_gazeteleri gz where$a$],
    array[$b$array['konut','isyeri','arsa','sirket','hisse','gazete','tv','dergi']$b$,
          $b$      'gazete', count(*) filter (where i.kategori = 'gazete'),
      'tv',     count(*) filter (where i.kategori = 'tv'),
      'dergi',  count(*) filter (where i.kategori = 'dergi'),$b$,
          $b$            or exists (select 1 from oyun.tv_kanal tk where i.varlik = 'tv' and tk.id = i.varlik_id and tk.ad ilike v_desen)
            or exists (select 1 from oyun.karikatur_dergi kd where i.varlik = 'dergi' and kd.id = i.varlik_id and kd.ad ilike v_desen)
            or exists (select 1 from oyun.oyuncu_gazeteleri gz where$b$], array[1,1,1]);

  perform oyun.yama_tek('public.ilan_varliklarim()'::regprocedure, '''tv''',
    array[$a$    'gazeteler', coalesce($a$],
    array[$b$    'tvler', coalesce((select jsonb_agg(jsonb_build_object('id', k.id, 'ad', k.ad, 'kasa', round(k.kasa),
        'takipci', (select count(*) from oyun.tv_takip tt where tt.kanal_id = k.id),
        'rayic', b.rayic, 'alt', b.alt, 'ust', b.ust, 'engel', oyun.medya_devir_engel('tv', k.id, p.id, null),
        'ilanda', exists (select 1 from oyun.ilanlar i where i.varlik = 'tv' and i.varlik_id = k.id and i.durum = 'yayinda')))
      from oyun.tv_kanal k cross join lateral oyun.ilan_bant('tv', k.id, null) b
      where k.sahip = p.id and k.aktif), '[]'::jsonb),
    'dergiler', coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'ad', d.ad,
        'sayi', (select count(*) from oyun.karikatur_sayi ks where ks.dergi_id = d.id),
        'rayic', b.rayic, 'alt', b.alt, 'ust', b.ust, 'engel', oyun.medya_devir_engel('dergi', d.id, p.id, null),
        'ilanda', exists (select 1 from oyun.ilanlar i where i.varlik = 'dergi' and i.varlik_id = d.id and i.durum = 'yayinda')))
      from oyun.karikatur_dergi d cross join lateral oyun.ilan_bant('dergi', d.id, null) b
      where d.sahip = p.id and d.aktif), '[]'::jsonb),
    'gazeteler', coalesce($b$], array[1]);

  perform oyun.yama_tek('public.tv_kanal_detay(bigint)'::regprocedure, 'satilik',
    array[$a$'benim', sahip, 'yayinciyim'$a$],
    array[$b$'satilik', (select jsonb_build_object('id', i.id, 'fiyat', i.fiyat) from oyun.ilanlar i
       where i.varlik = 'tv' and i.varlik_id = k.id and i.satici = k.sahip and i.durum = 'yayinda' and i.bitis > t),
    'benim', sahip, 'yayinciyim'$b$], array[1]);

  perform oyun.yama_tek('public.dergi_raf()'::regprocedure, 'satilik',
    array[$a$jsonb_build_object('id',d.id,'ad',d.ad,'slogan',d.slogan,$a$],
    array[$b$jsonb_build_object('id',d.id,'ad',d.ad,'slogan',d.slogan,
    'satilik',(select jsonb_build_object('id',i.id,'fiyat',i.fiyat) from oyun.ilanlar i
       where i.varlik='dergi' and i.varlik_id=d.id and i.satici=d.sahip and i.durum='yayinda' and i.bitis>oyun.simdi()),$b$], array[2]);

  perform oyun.yama_tek('public.tv_kasa(bigint,text,numeric)'::regprocedure, 'ilan_tv_kasa_kilit',
    array[$a$  elsif p_yon = 'cek' then$a$], array[$b$  elsif p_yon = 'cek' then
    perform oyun.ilan_tv_kasa_kilit(k.id);$b$], array[1]);
  perform oyun.yama_tek('public.tv_odul_koy(bigint,numeric)'::regprocedure, 'ilan_tv_kasa_kilit',
    array[$a$  if k.kasa < m then$a$], array[$b$  perform oyun.ilan_tv_kasa_kilit(k.id);
  if k.kasa < m then$b$], array[1]);
  perform oyun.yama_tek('public.tv_kutu_program_ac(bigint,text,timestamptz,text)'::regprocedure, 'ilan_tv_kasa_kilit',
    array[$a$ if k.kasa<50000 then$a$], array[$b$ perform oyun.ilan_tv_kasa_kilit(k.id);
 if k.kasa<50000 then$b$], array[1]);
end $yama$;
