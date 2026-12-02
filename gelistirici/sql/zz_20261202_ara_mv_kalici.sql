-- =====================================================================
-- 2026.12.02-2 · MİLLETVEKİLİ ARA SEÇİMİ — KALICI USUL (Ercan, 02.12.2026)
-- "Ara seçimlerde bu yöntemi kalıcı hale getir; vekil ve il sayısı değişebilir ama ara seçim için bu yöntem kalıcı olsun."
-- Kalıcı usul (zz_20261202_ara_mv_secim.sql):
--   1) Başvuru: milletvekili olmayan herkes boş sandalyesi olan illerin listesinden il seçer; ikamet şartı yok;
--      partililerin başvurusu Genel Başkana düşer, partisizler bağımsız aday olur.
--   2) Başvuru bitince sıralamayı genel başkanlar yapar; listeye alınmayan seçime giremez.
--   3) Yalnız boş sandalyesi olan illerde oturanlar oy kullanır.
--   4) Baraj (oyun.ayarlar.baraj) ve D'Hondt ara seçimin kendi oylarına göre; seçilenler yalnız boş koltuklara oturur.
-- Sayılar sabit DEĞİL: boş sandalye her an oyun.iller.mv_secim − görevdeki (engelsiz) vekil olarak hesaplanır;
-- milletvekili sayısı veya il dağılımı değişse de usul aynı kalır.
-- Standart takvim (oy günü G): başvuru G-1 00.00–20.00 · sıralama G 02.00'ye kadar · oy G 08.00–22.00 ·
-- sonuç 22.30 · göreve başlama G+1 00.00. Yönetim Portalı › Kontrol merkezi › "Ara seçim ilan et".
-- =====================================================================

-- Standart takvim
create or replace function oyun.ara_mv_standart(p_gun date, t timestamptz)
returns table(basvuru_bas timestamptz, basvuru_bit timestamptz, sira_bit timestamptz, oy_bas timestamptz,
              oy_bit timestamptz, sonuc_at timestamptz, goreve_bas timestamptz)
language sql stable set search_path = '' as $$
  select greatest(oyun.tr_an(p_gun - 1, 0), t), oyun.tr_an(p_gun - 1, 20), oyun.tr_an(p_gun, 2), oyun.tr_an(p_gun, 8),
         oyun.tr_an(p_gun, 22), oyun.tr_an(p_gun, 22, 30), oyun.tr_an(p_gun + 1, 0)
$$;

-- Açılış engeli (yoksa null). Hem portal ön izlemesi hem ara_mv_ac kullanır.
create or replace function oyun.ara_mv_ac_engeli(p_basvuru_bas timestamptz, p_basvuru_bit timestamptz, p_sira_bit timestamptz,
  p_oy_bas timestamptz, p_oy_bit timestamptz, p_sonuc_at timestamptz, p_goreve_bas timestamptz, t timestamptz) returns text
language sql stable set search_path = '' as $$
  select case
    when p_basvuru_bit < t + interval '8 hours' then 'Başvuru en az 8 saat açık kalmalı; bu gün için süre yetmiyor, daha ileri bir gün seç.'
    when not (p_basvuru_bas < p_basvuru_bit and p_basvuru_bit <= p_sira_bit and p_sira_bit < p_oy_bas
              and p_oy_bas < p_oy_bit and p_oy_bit <= p_sonuc_at and p_sonuc_at <= p_goreve_bas) then 'Ara seçim takvimi sırasız.'
    when (select coalesce(sum(oyun.ara_mv_bos(i.id)), 0) from oyun.iller i) = 0 then 'Boş milletvekilliği yok; ara seçime gerek yok.'
    when exists (select 1 from oyun.secimler where tur = 'mv_ara' and durum <> 'tamam' and not coalesce(sonuc ? 'iptal', false))
      then 'Süren bir milletvekili ara seçimi var.'
    when exists (select 1 from oyun.secimler g where g.tur in ('mv_on', 'mv') and g.durum <> 'tamam' and not coalesce(g.sonuc ? 'iptal', false)
                   and coalesce(g.goreve_bas, g.sonuc_at, g.oy_bit) > p_basvuru_bas and coalesce(g.basvuru_bas, g.oy_bas) < p_goreve_bas)
      then 'Bu tarihler süren ya da yaklaşan genel seçim süreciyle çakışıyor; genel seçimde bütün sandalyeler zaten yenilenir.'
  end
$$;

-- ara_mv_ac: aynı usul, korumalı
create or replace function oyun.ara_mv_ac(p_basvuru_bas timestamptz, p_basvuru_bit timestamptz, p_sira_bit timestamptz,
  p_oy_bas timestamptz, p_oy_bit timestamptz, p_sonuc_at timestamptz, p_goreve_bas timestamptz) returns bigint
language plpgsql set search_path = '' as $$
declare sid bigint; t timestamptz := oyun.simdi(); dm text; n int; il_n int; e text;
begin
  perform pg_advisory_xact_lock(hashtext('oyun.ara_mv_ac'));
  e := oyun.ara_mv_ac_engeli(p_basvuru_bas, p_basvuru_bit, p_sira_bit, p_oy_bas, p_oy_bit, p_sonuc_at, p_goreve_bas, t);
  if e is not null then raise exception '%', e; end if;
  dm := 'ara-mv-' || to_char(p_oy_bas at time zone 'Europe/Istanbul', 'YYYYMMDD');
  if exists (select 1 from oyun.secimler where tur = 'mv_ara' and donem = dm) then
    dm := dm || '-' || to_char(t at time zone 'Europe/Istanbul', 'HH24MISS'); end if;
  insert into oyun.secimler(tur, donem, basvuru_bas, basvuru_bit, oy_bas, oy_bit, sonuc_at, goreve_bas, ara, ara_neden)
  values ('mv_ara', dm, p_basvuru_bas, p_basvuru_bit, p_oy_bas, p_oy_bit, p_sonuc_at, p_goreve_bas, true, 'mv_ara')
  returning id into sid;
  insert into oyun.ara_mv_secim(secim_id, sira_bit, kutuk_at, olusturma) values (sid, p_sira_bit, t, t);
  select coalesce(sum(b), 0), count(*) filter (where b > 0) into n, il_n
    from (select oyun.ara_mv_bos(i.id) b from oyun.iller i) x;
  perform oyun.olay('secim', format(
    'Milletvekili ara seçimi ilan edildi: %s ilde %s boş sandalye. Başvuru %s – %s; genel başkanların sıralaması %s''e kadar; oylama %s, %s–%s. Yalnız boş sandalyesi olan illerde oturanlar oy kullanır; milletvekili olmayan herkes, oturduğu ile bakılmaksızın boş sandalyesi olan bir ilden aday olabilir.',
    il_n, n, oyun.tr_tarih_saat(p_basvuru_bas), oyun.tr_tarih_saat(p_basvuru_bit), oyun.tr_tarih_saat(p_sira_bit),
    to_char(p_oy_bas at time zone 'Europe/Istanbul', 'DD.MM.YYYY'), to_char(p_oy_bas at time zone 'Europe/Istanbul', 'HH24:MI'),
    to_char(p_oy_bit at time zone 'Europe/Istanbul', 'HH24:MI')), null, null, t);
  return sid;
end $$;

-- Yönetim Portalı işlemi: "Ara seçim ilan et"
insert into oyun.yp_katalog (islem, baslik, aciklama, grup, kritik, geri_alinabilir, onay_metni) values
  ('mv_ara_ac', 'Milletvekili ara seçimi ilan et',
   'Boş milletvekillikleri için kalıcı ara seçim usulünü başlatır: il seçerek başvuru, genel başkan sıralaması, yalnız boş illerde oy, ara seçim oylarına göre baraj ve D''Hondt.',
   'secim', true, true, 'ONAYLIYORUM')
on conflict (islem) do update set baslik = excluded.baslik, aciklama = excluded.aciklama, grup = excluded.grup,
  kritik = excluded.kritik, geri_alinabilir = excluded.geri_alinabilir, onay_metni = excluded.onay_metni;

create or replace function oyun.yp_on_mv_ara_ac(p jsonb) returns jsonb
language plpgsql stable set search_path = '' as $$
declare t timestamptz := oyun.simdi(); g date; k record; e text; liste jsonb; uyari jsonb := '[]'::jsonb; n int; il_n int;
begin
  begin g := (p->>'gun')::date; exception when others then return jsonb_build_object('engel', 'Ara seçim gününü seç.'); end;
  if g is null then return jsonb_build_object('engel', 'Ara seçim gününü seç.'); end if;
  select * into k from oyun.ara_mv_standart(g, t);
  e := oyun.ara_mv_ac_engeli(k.basvuru_bas, k.basvuru_bit, k.sira_bit, k.oy_bas, k.oy_bit, k.sonuc_at, k.goreve_bas, t);
  select coalesce(sum(b), 0), count(*) filter (where b > 0) into n, il_n from (select oyun.ara_mv_bos(i.id) b from oyun.iller i) x;
  select coalesce(jsonb_agg(jsonb_build_object('tur_ad', i.ad, 'bos', oyun.ara_mv_bos(i.id)) order by i.ad collate "tr-TR-x-icu"), '[]'::jsonb)
    into liste from oyun.iller i where oyun.ara_mv_bos(i.id) > 0;
  if k.basvuru_bas > oyun.tr_an(g - 1, 0) then
    uyari := uyari || to_jsonb(format('Başvuru şimdi açılır (%s) ve %s''de kapanır.', oyun.tr_tarih_saat(k.basvuru_bas), oyun.tr_tarih_saat(k.basvuru_bit))); end if;
  uyari := uyari || to_jsonb(format('Takvim: başvuru %s – %s · sıralama %s''e kadar · oy %s 08.00–22.00 · sonuç 22.30 · göreve başlama %s.',
    oyun.tr_tarih_saat(k.basvuru_bas), oyun.tr_tarih_saat(k.basvuru_bit), oyun.tr_tarih_saat(k.sira_bit), to_char(g, 'DD.MM.YYYY'), oyun.tr_tarih_saat(k.goreve_bas)));
  uyari := uyari || to_jsonb('Seçim gününe kadar boşalan yeni sandalyeler de kendiliğinden bu ara seçime dahil olur.'::text);
  uyari := uyari || to_jsonb(format('Bütün oyunculara duyuru ve gazete ilanı gider (%s kişi).', (select count(*) from oyun.profiller where not yasakli)));
  return jsonb_build_object('ozet', format('Milletvekili ara seçimi %s: %s ilde %s boş sandalye.', to_char(g, 'DD.MM.YYYY'), il_n, n),
    'etkilenen', liste, 'sayi', jsonb_array_length(liste), 'uyarilar', uyari, 'engel', e,
    'parmak', md5(g::text || n::text || il_n::text || coalesce(e, '')));
end $$;

create or replace function oyun.yp_uy_mv_ara_ac(p jsonb) returns jsonb
language plpgsql set search_path = '' as $$
declare t timestamptz := oyun.simdi(); g date := (p->>'gun')::date; k record; o jsonb; sid bigint; metin text; n int;
begin
  o := oyun.yp_on_mv_ara_ac(p);
  if o->>'engel' is not null then raise exception '%', o->>'engel'; end if;
  select * into k from oyun.ara_mv_standart(g, t);
  sid := oyun.ara_mv_ac(k.basvuru_bas, k.basvuru_bit, k.sira_bit, k.oy_bas, k.oy_bit, k.sonuc_at, k.goreve_bas);
  metin := format('Resmî duyuru · Milletvekili ara seçimi %s günü 08.00–22.00 arasında boş sandalyesi olan illerde yapılacak. '
    || 'Başvuru %s – %s: milletvekili olmayan herkes, oturduğu ile bakılmaksızın boş sandalyesi olan bir ili seçerek başvurabilir (Gündem › Milletvekili Ara Seçimi). '
    || 'Aday sıralamasını genel başkanlar %s''e kadar yapar. Yalnız ara seçim illerinde oturanlar oy kullanır.',
    to_char(g, 'DD.MM.YYYY'), oyun.tr_tarih_saat(k.basvuru_bas), oyun.tr_tarih_saat(k.basvuru_bit), oyun.tr_tarih_saat(k.sira_bit));
  n := oyun.yp_bildir_herkese(metin, t);
  perform oyun.gazete_ekle('duyuru', format('Milletvekili ara seçimi %s', to_char(g, 'DD.MM.YYYY')), metin, null, t);
  return jsonb_build_object('ozet', format('Milletvekili ara seçimi kuruldu (#%s).', sid), 'hedef', '#' || sid,
    'once', '{}'::jsonb, 'sonra', jsonb_build_object('secim_id', sid), 'bildirim', n);
end $$;

-- Geri alma: yalnız henüz kimse başvurmadıysa ve oylama başlamadıysa
create or replace function oyun.yp_gr_mv_ara_ac(r oyun.yp_islem, p_uygula boolean) returns jsonb
language plpgsql set search_path = '' as $$
declare sid bigint := (r.sonra->>'secim_id')::bigint; s oyun.secimler; t timestamptz := oyun.simdi(); e text;
begin
  select * into s from oyun.secimler where id = sid and tur = 'mv_ara';
  e := case
    when s.id is null then 'Ara seçim bulunamadı.'
    when s.durum <> 'bekliyor' or coalesce(s.sonuc ? 'iptal', false) then 'Ara seçim zaten bitmiş ya da iptal edilmiş.'
    when t >= s.oy_bas then 'Oylama başladı; geri alınamaz.'
    when exists (select 1 from oyun.ara_mv_basvuru b where b.secim_id = sid) then 'Başvuru yapılmış (ücret ödenmiş); geri alınamaz.'
  end;
  if e is not null then return jsonb_build_object('engel', e); end if;
  if p_uygula then
    update oyun.secimler set durum = 'tamam', sonuc = coalesce(sonuc, '{}'::jsonb) || jsonb_build_object('iptal', 'Yönetim ara seçim ilanını geri aldı')
     where id = sid;
    perform oyun.olay('secim', 'Milletvekili ara seçimi ilanı yönetim tarafından geri alındı.', null, null, t);
  end if;
  return jsonb_build_object('ozet', format('Ara seçim #%s iptal edilir.', sid), 'sayi', 1);
end $$;

revoke all on function oyun.yp_on_mv_ara_ac(jsonb), oyun.yp_uy_mv_ara_ac(jsonb), oyun.yp_gr_mv_ara_ac(oyun.yp_islem, boolean),
  oyun.ara_mv_standart(date, timestamptz), oyun.ara_mv_ac_engeli(timestamptz, timestamptz, timestamptz, timestamptz, timestamptz, timestamptz, timestamptz, timestamptz)
  from public, anon, authenticated;
