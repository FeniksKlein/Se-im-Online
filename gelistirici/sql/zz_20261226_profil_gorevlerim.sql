-- 26.12.2026 (Destek #3704, Ercan: "yayına al"): Profilim › "Görevlerim ve üyeliklerim" ile "Neye başvurabilirim?".
-- Yalnız okuma. Oyuncu yalnız kendi kaydını görür. Şartların asıl denetimi ilgili işlemde aynen sürer; buradaki liste yol gösterir.
create or replace function public.profil_gorevlerim() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); u uuid := p.id; t timestamptz := oyun.simdi(); v_kidem numeric; v_basamak int; v_gun int; v_para numeric;
        g jsonb; m jsonb; b jsonb := '[]'::jsonb; v_ruhsat text; v_akd boolean; v_sinav boolean; v_mv timestamptz; v_mvbit timestamptz; v_bel timestamptz; v_belbit timestamptz;
        r record; v_vali text; v_dbas boolean; v_yetkili boolean; v_yasak boolean;
begin
  if u is null then raise exception 'Giriş yapmalısın.'; end if;
  v_kidem := oyun.kidem_puani(u); v_basamak := oyun.statu_basamak(v_kidem);
  v_yasak := oyun.vali_aktif(u) or exists (select 1 from oyun.mahkeme_uye mu where mu.user_id = u); -- valiler ve Yüksek Mahkeme üyeleri siyaset yapamaz
  v_gun := floor(extract(epoch from t - p.olusturma) / 86400)::int;
  select para into v_para from oyun.cuzdan where user_id = u;

  select coalesce(jsonb_agg(jsonb_build_object('grup', x.grup, 'ad', x.ad, 'yer', x.yer, 'bas', x.bas, 'git', x.git, 'ref', x.ref) order by x.s, x.bas), '[]'::jsonb) into g from (
    select 1 s, 'Devlet' grup, case mk.tur when 'mv' then 'Milletvekili' when 'bel' then 'Belediye Başkanı' when 'cb' then 'Cumhurbaşkanı' when 'cb_yardimcisi' then 'Cumhurbaşkanı Yardımcısı'
             when 'tbmm' then 'TBMM Başkanı' when 'bskv' then 'TBMM Başkanvekili' when 'grup_bskv' then 'Grup Başkanvekili' when 'elci' then 'Büyükelçi' when 'bakan' then 'Bakan' else initcap(mk.tur) end ad,
           case when mk.tur in ('mv', 'bel') then (select i.ad from oyun.iller i where i.id = mk.il_id)
                when mk.tur = 'elci' then (select w.ad from oyun.dunya_ulke w where w.kod = mk.bakanlik)
                when mk.tur = 'bakan' then (select bk.ad from oyun.bakanliklar bk where bk.kod = mk.bakanlik) end yer,
           mk.bas, case when mk.tur in ('mv', 'tbmm', 'bskv', 'grup_bskv') then 'meclis' when mk.tur in ('bel', 'bakan') then mk.tur when mk.tur = 'elci' then 'gorevmasa' else 'makam' end git, null::bigint ref
      from oyun.makamlar mk where mk.user_id = u and mk.bit is null
    union all
    select 1, 'Devlet', 'Vali', (select i.ad from oyun.iller i where i.id = a.il_id), a.bas, 'valilik', null from oyun.icisleri_atama a
      where a.hedef = u and a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > t)
    union all
    select 1, 'Devlet', oyun.makam_yrd_ad(y.tur, y.bakanlik, y.il_id), null, y.bas, 'gorevmasa', null from oyun.makam_yardimci y where y.user_id = u and y.bitis is null
    union all
    select 1, 'Yargı', case when mu.sira = 1 then 'Yüksek Mahkeme Başkanı' else 'Yüksek Mahkeme Üyesi' end, null, mu.bas, 'adliye', null from oyun.mahkeme_uye mu where mu.user_id = u
    union all
    select 2, 'Parti', 'Genel Başkan', pa.ad, (select max(pg.bas) from oyun.parti_gorev_gecmis pg where pg.user_id = u and pg.parti_id = pa.id and pg.tur = 'gb' and pg.bit is null), 'gb', pa.id
      from oyun.partiler pa where pa.gb = u and not coalesce(pa.kapali, false)
    union all
    select 2, 'Parti', coalesce(nullif(btrim(gy.gorev), '') || ' ', '') || 'Genel Başkan Yardımcısı', (select pa.ad from oyun.partiler pa where pa.id = gy.parti_id), gy.atama, 'gorevmasa', gy.parti_id from oyun.parti_gby gy where gy.user_id = u
    union all
    select 2, 'Parti', 'Parti Sözcüsü', (select pa.ad from oyun.partiler pa where pa.id = sz.parti_id), sz.zaman, 'parti', sz.parti_id from oyun.parti_sozcu sz where sz.user_id = u
    union all
    select 2, 'Parti', 'İl Başkanı', (select i.ad from oyun.iller i where i.id = tg.il_id) || ' · ' || (select pa.kisa from oyun.partiler pa where pa.id = tg.parti_id), tg.atama, 'gorevmasa', tg.parti_id
      from oyun.parti_teskilat_gorev tg where tg.user_id = u and tg.aktif
    union all
    select 2, 'Parti', oyun.kol_ad(k.tur) || ' Başkanı', (select pa.ad from oyun.partiler pa where pa.id = k.parti_id), k.baskan_at, 'parti', k.parti_id from oyun.parti_kol k where k.baskan = u
    union all
    select 3, 'Dernek', 'Dernek Başkanı', d.ad, d.kurulus, 'dernek', d.id from oyun.dernekler d where d.baskan = u and not d.kapali
    union all
    select 3, 'Dernek', coalesce((select oyun.dernek_gorev_ad(yg.gorev) from oyun.dernek_yk_gorev yg where yg.dernek_id = d.id and yg.user_id = u), 'Yönetim Kurulu Üyesi'), d.ad,
           coalesce((select yg.zaman from oyun.dernek_yk_gorev yg where yg.dernek_id = d.id and yg.user_id = u), du.katilim), 'dernek', d.id
      from oyun.dernek_uyeler du join oyun.dernekler d on d.id = du.dernek_id and not d.kapali where du.user_id = u and du.rol = 'yonetim' and d.baskan is distinct from u
    union all
    select 3, 'Dernek', 'Dernek İl Başkanı', d.ad || ' · ' || (select i.ad from oyun.iller i where i.id = ds.il_id), ds.il_baskani_at, 'dernek', d.id
      from oyun.dernek_sube ds join oyun.dernekler d on d.id = ds.dernek_id and not d.kapali where ds.il_baskani = u
    union all
    select 4, 'Meslek', case when o.il_id = 0 then 'Türkiye Odalar Birliği Başkanı' else 'Ticaret Odası Başkanı' end, (select i.ad from oyun.iller i where i.id = o.il_id), o.baskan_bas, 'oda', o.il_id from oyun.oda o where o.baskan = u
    union all
    select 4, 'Sendika', 'İşçi Sendikası Başkanı', s.ad, s.baskan_bas, 'isen', s.id from oyun.isen s where s.baskan = u and not s.kapali
    union all
    select 4, 'Sendika', 'İşveren Sendikası Başkanı', s.ad, null, 'oda', null from oyun.sendika s where s.baskan = u and not s.kapali
    union all
    select 4, 'Meslek', 'Türkiye Barosu Başkanı', null, br.baskan_bas, 'baro', null from oyun.baro br where br.baskan = u
    union all
    select 5, 'İş', 'Çalışan', s.ad, ih.baslama, 'istihdam', s.id from oyun.istihdam ih join oyun.sirketler s on s.id = ih.sirket_id where ih.user_id = u and ih.durum = 'aktif'
  ) x;

  select coalesce(jsonb_agg(jsonb_build_object('grup', x.grup, 'ad', x.ad, 'bas', x.bas, 'git', x.git, 'ref', x.ref) order by x.s, x.bas), '[]'::jsonb) into m from (
    select 1 s, 'Parti' grup, pa.ad, p.parti_at bas, 'parti' git, pa.id ref from oyun.partiler pa where pa.id = p.parti_id
    union all select 2, 'Dernek', d.ad, du.katilim, 'dernek', d.id from oyun.dernek_uyeler du join oyun.dernekler d on d.id = du.dernek_id and not d.kapali where du.user_id = u
    union all select 3, 'İşçi sendikası', s.ad, iu.katilim, 'isen', s.id from oyun.isen_uye iu join oyun.isen s on s.id = iu.sendika_id and not s.kapali where iu.user_id = u
    union all select 4, 'Baro', 'Türkiye Barosu', bu.kayit_at, 'baro', null from oyun.baro_uyeleri bu where bu.user_id = u and bu.durum = 'aktif'
    union all select 5, 'Hukuk bürosu', hb.ad, hu.tarih, 'buro', hb.id from oyun.hukuk_buro_uyeleri hu join oyun.hukuk_burolari hb on hb.id = hu.buro_id and hb.aktif where hu.avukat_id = u and hu.durum = 'aktif'
  ) x;

  -- ============ Neye başvurabilirim? ============ durum: acik (şimdi yapılabilir) · bekle (bir şart eksik) · suruyor (başlamış)
  if p.parti_id is null and not v_yasak then
    b := b || jsonb_build_object('kod', 'parti', 'ad', 'Bir partiye üye ol', 'not', 'Parti görevleri ve parti adaylığı için ilk adım.', 'durum', 'acik', 'git', 'partiler');
  end if;
  b := b || jsonb_build_object('kod', 'dernek', 'ad', 'Bir derneğe üye ol', 'not', 'Üyeler yönetim kuruluna ve il başkanlığına seçilebilir.', 'durum', 'acik', 'git', 'dernekler');
  if not exists (select 1 from oyun.istihdam ih where ih.user_id = u and ih.durum = 'aktif') then
    b := b || jsonb_build_object('kod', 'is', 'ad', 'Bir şirkette çalış', 'not', 'İlanlara bak, mesai yap, maaş al.', 'durum', 'acik', 'git', 'istihdam');
  end if;

  select durum into v_ruhsat from oyun.avukat_ruhsat where user_id = u;
  select true, sinav_gecildi is not null into v_akd, v_sinav from oyun.hukuk_akademisi where user_id = u;
  if v_ruhsat is distinct from 'aktif' and v_ruhsat is distinct from 'iptal' then
    b := b || jsonb_build_object('kod', 'avukat', 'ad', 'Avukat ol', 'git', 'adliye', 'durum', case when v_ruhsat is not null or coalesce(v_akd, false) then 'suruyor' else 'acik' end,
      'not', case when v_ruhsat = 'askida' then 'Ruhsatın askıda. Adliye ekranından yeniden etkinleştirebilirsin.'
                  when v_ruhsat = 'bekliyor' then 'Ruhsat başvurun bekleme listesinde. Harç: 100.000 ₺.'
                  when coalesce(v_sinav, false) then 'Sınavı geçtin. Staj vakalarını bitirip ruhsat başvurusu yap.'
                  when coalesce(v_akd, false) and v_gun < 7 then 'Akademiye kayıtlısın. Sınav ' || to_char((p.olusturma + interval '7 days') at time zone 'Europe/Istanbul', 'DD.MM HH24:MI') || ' tarihinde açılır.'
                  when coalesce(v_akd, false) then 'Akademiye kayıtlısın. Sınava girebilirsin: 20 soruda 16 doğru.'
                  else 'Hukuk Akademisi''ne kaydol, sınavı geç, ruhsat al. Ruhsat harcı 100.000 ₺.' end);
  end if;

  if not oyun.vali_aktif(u) then
    select h.durum into v_vali from oyun.vali_havuz h where h.user_id = u;
    if v_vali is distinct from 'aday' then
      v_yetkili := exists (select 1 from oyun.vali_akademi a where a.user_id = u);
      b := b || jsonb_build_object('kod', 'vali', 'ad', 'Vali ol', 'git', 'valilik', 'durum', case when v_yetkili then 'suruyor' when v_gun < 7 then 'bekle' else 'acik' end,
        'not', case when exists (select 1 from oyun.vali_akademi a where a.user_id = u and a.sinav_gecildi is not null) then 'Sınavı geçtin. Valilik ekranından vali havuzuna girebilirsin.'
                    when v_yetkili then 'Mülki İdare Akademisi''ne kayıtlısın. Sınavı geçince vali havuzuna girersin.'
                    when v_gun < 7 then 'Hesabın 7 günlük olmalı: ' || to_char((p.olusturma + interval '7 days') at time zone 'Europe/Istanbul', 'DD.MM HH24:MI') || '.'
                    else 'Mülki İdare Akademisi''ne kaydol (25.000 ₺), sınavı geç. Valiler parti üyesi olamaz.' end);
    end if;
  end if;

  select s.basvuru_bas, s.basvuru_bit into v_mv, v_mvbit from oyun.secimler s where s.tur = 'mv_on' and not s.ara and s.durum = 'bekliyor' and s.basvuru_bit > t order by s.basvuru_bas limit 1;
  if v_mv is not null and not v_yasak then
    b := b || jsonb_build_object('kod', 'mv', 'ad', 'Milletvekili adayı ol', 'git', 'sandik', 'durum', case when t >= v_mv then 'acik' else 'bekle' end,
      'not', 'Başvuru: ' || to_char(v_mv at time zone 'Europe/Istanbul', 'DD.MM HH24:MI') || ' – ' || to_char(v_mvbit at time zone 'Europe/Istanbul', 'DD.MM HH24:MI') || '.');
  end if;
  select s.basvuru_bas, s.basvuru_bit into v_bel, v_belbit from oyun.secimler s where s.tur = 'bel_on' and not s.ara and s.durum = 'bekliyor' and s.basvuru_bit > t order by s.basvuru_bas limit 1;
  if v_bel is not null and not v_yasak then
    b := b || jsonb_build_object('kod', 'bel', 'ad', 'Belediye başkanı adayı ol', 'git', 'sandik', 'durum', case when t >= v_bel then 'acik' else 'bekle' end,
      'not', 'Başvuru: ' || to_char(v_bel at time zone 'Europe/Istanbul', 'DD.MM HH24:MI') || ' – ' || to_char(v_belbit at time zone 'Europe/Istanbul', 'DD.MM HH24:MI') || '.');
  end if;

  v_dbas := exists (select 1 from oyun.dernekler d where d.baskan = u and not d.kapali);
  for r in select * from (values ('sirketkur', 'Şirket kur', 'sirket_statu', true), ('gazete', 'Gazete kur', 'gazete_statu', not exists (select 1 from oyun.oyuncu_gazeteleri gz where gz.sahip = u and gz.aktif)),
                                 ('dernekkur', 'Dernek kur', 'dernek_statu', not v_dbas), ('ajans', 'Reklam ve anket ajansı kur', 'ajans_statu', true),
                                 ('partikur', 'Parti kur', 'parti_kurucu_statu', p.parti_id is null and not v_yasak), ('banka', 'Banka kur', 'banka_statu', true)) q(kod, ad, anahtar, goster) loop
    continue when not r.goster;
    b := b || jsonb_build_object('kod', r.kod, 'ad', r.ad, 'git', r.kod, 'durum', case when v_basamak >= oyun.tf(r.anahtar)::int then 'acik' else 'bekle' end,
      'not', case when v_basamak >= oyun.tf(r.anahtar)::int then 'Kıdemin yetiyor. Ücret ve diğer şartlar kurma ekranında yazar.'
                  else format('%s kıdem gerekir; sende %s var.', oyun.statu_esik(oyun.tf(r.anahtar)::int), v_kidem) end);
  end loop;

  return jsonb_build_object('kidem', v_kidem, 'statu', oyun.statu_ad(v_basamak), 'gorevler', g, 'uyelikler', m, 'basvuru', b, 'zaman', t);
end $f$;
revoke all on function public.profil_gorevlerim() from public, anon;
grant execute on function public.profil_gorevlerim() to authenticated, service_role;
