-- 16.12.2026 · MASAK "denetçi gözü" puanlaması + karar önerisi (Ercan: "gereksiz incelemelerle boğulmayalım; karar önerisi de olsun")
--
-- Sorun (son 8 gün, canlı veri): dosya olan ~60 işaretin kararı verilenlerinin %90'ından fazlası "temiz" çıktı.
-- Sebep: eski puan büyük tutarı, yeni hesabı ve "7 günde başka işaret"i kanıt gibi sayıyordu. Tek bir havale aynı anda
-- büyük havale + sık aktarım + yeni hesap işareti üretip birbirinin puanını yükseltiyordu (kendi kendini besleyen puan).
--
-- Yeni kural: bir işaret ancak KANIT varsa dosya olur. Kanıt sınıfları:
--   İlişki      : aynı cihaz (2), aynı bağlantı (1), davet bağı (1), karşı hesap kapatılmış (2)
--   Karşılıksız : veren kazancını bu hesaba aktarıyor ve hiç satın alması yok (2), para tek yönlü ve geri dönmüyor (1)
--   Sicil       : 30 günde el koyma (2), karşı tarafta el koyma (1), ihtar (1)
--   Örüntü      : hileye özgü tür (2), birden çok besleme hesap (2), toplanan paranın bağlı hesaplardan gelmesi (2),
--                 servetin yarıdan fazlası hediye (2), 7 günde 3+ ayrı kişiyle işaret (1), başka dosya düzeyi işaret (1)
-- Kanıt puanı 2'nin altındaysa puan eşiğin altında tutulur → kayıt "İzleme"de kalır, kimseye iş çıkarmaz.
-- Tutar büyüklüğü ve hesabın yeni olması yalnız önem katar; tek başına dosya açtırmaz.
-- Kendi satın aldığı parayı hediye etmek (kural: satın alınan + 25 bin ₺ serbest) ve iki yönlü ticaret puanı düşürür.
--
-- oyun.masak_karar_oneri(m): açık dosya için "temiz / ihtar / el koy (tutar) / incele" önerisi + gerekçe + kontrol adımları.
-- Öneri bağlayıcı değildir; kararı yine Finans Masası verir.

create or replace function oyun.masak_oz(p_user uuid, p_karsi uuid, t timestamptz)
returns jsonb language plpgsql stable security definer set search_path to '' as $$
declare gid numeric := 0; don numeric := 0; satin numeric := 0; bedava numeric := 0; ticari numeric := 0; e numeric;
begin
  -- p_karsi = parayı veren, p_user = parayı alan (bütün MASAK işaretlerinde para user_id'dedir)
  if p_user is null or p_karsi is null or p_user = p_karsi then return '{}'::jsonb; end if;
  e := coalesce((select endeks from oyun.ulke where id = 1), 1);
  select coalesce(sum(x.tutar) filter (where x.yon = 1), 0), coalesce(sum(x.tutar) filter (where x.yon = -1), 0) into gid, don from (
    select bt.tutar, 1 yon from oyun.banka_transfer bt where bt.gonderen = p_karsi and bt.alici = p_user and bt.zaman > t - interval '30 days' and bt.zaman <= t
    union all select bt.tutar, -1 from oyun.banka_transfer bt where bt.gonderen = p_user and bt.alici = p_karsi and bt.zaman > t - interval '30 days' and bt.zaman <= t
    union all select sb.tutar, 1 from oyun.serbest_bagis_kayit sb where sb.gonderen = p_karsi and sb.alici_tur = 'oyuncu' and sb.alici_id = p_user::text and sb.zaman > t - interval '30 days' and sb.zaman <= t
    union all select sb.tutar, -1 from oyun.serbest_bagis_kayit sb where sb.gonderen = p_user and sb.alici_tur = 'oyuncu' and sb.alici_id = p_karsi::text and sb.zaman > t - interval '30 days' and sb.zaman <= t) x;
  select coalesce(sum(h.tutar) filter (where h.tur = 'satin_alma'), 0),
         coalesce(sum(h.tutar) filter (where h.zaman > t - interval '30 days' and h.tur in ('maas','ek_is','gorev','davet','hosgeldin','ogretici_odul','rehber_odul','reklam_odul','destek','hemsehri','odul','hibe','kart','fon')), 0),
         coalesce(sum(h.tutar) filter (where h.zaman > t - interval '30 days' and h.tur in ('sirket','gelir','telif','piyasa','sinema','emlak','meslek','muzayede','kira','tesis','gazete_yazar')), 0)
    into satin, bedava, ticari
    from oyun.hesap_hareket h where h.user_id = p_karsi and h.tutar > 0 and h.zaman <= t;
  return jsonb_build_object('giden', gid, 'donen', don, 'net', gid - don, 'satin', satin, 'bedava', bedava, 'ticari', ticari,
    'tek_yon', gid >= 25000 * e and don < gid * 0.1,
    'kazanc_aktarma', satin = 0 and gid >= 25000 * e and gid >= 0.6 * (bedava + ticari),
    'kazanc_pay', case when bedava + ticari > 0 then round(100 * gid / (bedava + ticari)) end,
    'satin_karsilar', gid > 0 and satin >= gid,
    'karsilikli', gid > 0 and don >= gid * 0.4,
    'davet', exists (select 1 from oyun.davet d where (d.davet_eden = p_user and d.davet_edilen = p_karsi) or (d.davet_eden = p_karsi and d.davet_edilen = p_user)));
end $$;

create or replace function oyun.masak_onem(p_tur text, p_user uuid, p_karsi uuid, p_tutar numeric, t timestamptz, p_haric bigint default null)
returns jsonb language plpgsql stable security definer set search_path to '' as $$
declare puan int; nd text[] := '{}'; e numeric; esik numeric; kat numeric; n int; n2 int; bag text; a oyun.guvenlik_ayar; oz jsonb; ki int := 0; kk int := 0; ks int := 0; ko int := 0; k int; kapi int; v numeric;
        gelir_turu boolean := p_tur in ('ani_servet','buyuk_kar_payi','kredi_sermaye','parti_harcama','buyuk_devir','tekrarlayan_ticaret');
        aktarim boolean := p_tur in ('buyuk_havale','yeni_hesap_aktarim','sik_aktarim','besleme_hesap','hesap_bosaltma','takipte_aktarim','tekrarlayan_ticaret','buyuk_devir','yuksek_maas','devir_oncesi_bosaltma');
begin
  if p_tur = 'elle' then return jsonb_build_object('puan', 100, 'kanit', 9, 'nedenler', jsonb_build_array('görevli açtı')); end if;
  select * into a from oyun.guvenlik_ayar where id = 1;
  kapi := coalesce(a.masak_puan_esik, 40);
  e := coalesce((select endeks from oyun.ulke where id = 1), 1);
  -- Türün tek başına ağırlığı: hiçbir olağan tür tek başına eşiğe ulaşmaz
  puan := case p_tur when 'takipte_aktarim' then 45 when 'sirket_bosaltma' then 40 when 'muzayede_asiri' then 40 when 'devir_oncesi_bosaltma' then 40
    when 'besleme_hesap' then 30 when 'davet_suistimal' then 25 when 'para_toplama' then 20 when 'hesap_bosaltma' then 20 when 'hizli_zenginlesme' then 20
    when 'cari_borc' then 20 when 'yuksek_maas' then 20 when 'buyuk_sponsorluk' then 20 when 'ihale_kayirma' then 20
    when 'yeni_hesap_aktarim' then 15 when 'sik_aktarim' then 15
    when 'buyuk_havale' then 10 when 'buyuk_devir' then 10 when 'tekrarlayan_ticaret' then 10 when 'buyuk_kar_payi' then 10 when 'parti_harcama' then 10
    when 'ani_servet' then 5 when 'kredi_sermaye' then 0 else 30 end;
  if p_tur in ('takipte_aktarim','sirket_bosaltma','muzayede_asiri','devir_oncesi_bosaltma') then ko := ko + 2; nd := array_append(nd, 'hileye özgü işlem kalıbı'::text);
  elsif p_tur = 'besleme_hesap' then ko := ko + 1; end if;

  -- 1) İlişki
  bag := oyun.masak_bag(p_user, p_karsi);
  if bag = 'cihaz' then puan := puan + 35; ki := ki + 2; nd := array_append(nd, 'iki taraf aynı cihazı kullanmış'::text);
  elsif bag = 'ip' then puan := puan + 12; ki := ki + 1; nd := array_append(nd, 'iki taraf aynı internet bağlantısını kullanmış'::text); end if;
  if p_karsi is not null then
    oz := oyun.masak_oz(p_user, p_karsi, t);
    if coalesce((oz->>'davet')::boolean, false) then puan := puan + 8; ki := ki + 1; nd := array_append(nd, 'aralarında davet bağı var'::text); end if;
    if exists (select 1 from oyun.profiller where id = p_karsi and yasakli) then puan := puan + 15; ki := ki + 2; nd := array_append(nd, 'karşı hesap kapatılmış'::text); end if;
    -- 2) Karşılıksızlık (ekonomik öz): yalnız para aktarımı türlerinde
    if aktarim then
      if coalesce((oz->>'kazanc_aktarma')::boolean, false) then
        puan := puan + 20; kk := kk + 2;
        nd := array_append(nd, format('veren hesap hiç para satın almamış; 30 günlük kazancının %%%s''i kadarını bu hesaba aktarmış', least(999, coalesce((oz->>'kazanc_pay')::int, 100))));
      end if;
      if coalesce((oz->>'tek_yon')::boolean, false) then
        puan := puan + 10; kk := kk + 1; nd := array_append(nd, format('30 günde %s ₺ tek yönlü gitmiş, geri dönüş yok', oyun.tl((oz->>'giden')::numeric)));
      end if;
      if coalesce((oz->>'satin_karsilar')::boolean, false) then
        puan := puan - 15; kk := kk - 1; nd := array_append(nd, 'veren bu tutardan fazlasını gerçek parayla satın almış (kendi parası)'::text);
      elsif coalesce((oz->>'karsilikli')::boolean, false) and p_tur <> 'besleme_hesap' then
        puan := puan - 10; nd := array_append(nd, 'para iki yönde de akıyor (ticaret ya da borç ilişkisi olabilir)'::text);
      end if;
    end if;
  end if;

  -- 3) Sicil (büyük ama olağan gelir türlerinde sicil tek başına dosya açtırmaz)
  if gelir_turu then null;
  elsif p_user is not null and exists (select 1 from oyun.masak m where m.user_id = p_user and m.durum = 'el_koyuldu' and m.karar_zaman between t - interval '30 days' and t and m.id is distinct from p_haric) then
    puan := puan + 20; ks := ks + 2; nd := array_append(nd, 'son 30 günde hakkında el koyma kararı var'::text);
  elsif p_karsi is not null and exists (select 1 from oyun.masak m where m.user_id = p_karsi and m.durum = 'el_koyuldu' and m.karar_zaman between t - interval '30 days' and t and m.id is distinct from p_haric) then
    puan := puan + 10; ks := ks + 1; nd := array_append(nd, 'karşı tarafta son 30 günde el koyma kararı var'::text);
  elsif p_user is not null and exists (select 1 from oyun.masak m where m.user_id = p_user and m.durum = 'ihtar' and m.tur <> 'kredi_sermaye' and m.karar_zaman between t - interval '30 days' and t and m.id is distinct from p_haric) then
    puan := puan + 10; ks := ks + 1; nd := array_append(nd, 'son 30 günde ihtar almış'::text);
  end if;

  -- 4) Örüntü
  if p_tur in ('besleme_hesap', 'sik_aktarim', 'para_toplama') and p_user is not null then
    select count(distinct m.karsi_id) into n from oyun.masak m
     where m.user_id = p_user and m.tur = 'besleme_hesap' and m.zaman between t - interval '30 days' and t and m.karsi_id is distinct from p_karsi and m.id is distinct from p_haric;
    if n >= 2 then puan := puan + 25; ko := ko + 2; nd := array_append(nd, format('%s ayrı hesaptan daha besleniyor olabilir', n)); end if;
  end if;
  if p_tur = 'para_toplama' and p_user is not null then
    -- Para toplama ancak gönderenler alıcıya bağlıysa şüphelidir (bağış kampanyası değil, huni)
    select count(*), count(*) filter (where oyun.masak_bag(p_user, x.g) is not null
              or exists (select 1 from oyun.davet d where (d.davet_eden = p_user and d.davet_edilen = x.g) or (d.davet_eden = x.g and d.davet_edilen = p_user)))
      into n, n2 from (
        select distinct bt.gonderen g from oyun.banka_transfer bt where bt.alici = p_user and bt.zaman > t - interval '24 hours' and bt.zaman <= t
        union select distinct sb.gonderen from oyun.serbest_bagis_kayit sb where sb.alici_tur = 'oyuncu' and sb.alici_id = p_user::text and sb.zaman > t - interval '24 hours' and sb.zaman <= t
        limit 40) x;
    if n2 >= 2 then puan := puan + 30; ko := ko + 2; nd := array_append(nd, format('para gönderen %s hesabın %s''i alıcıyla aynı cihaz, bağlantı ya da davet bağına sahip', n, n2)); end if;
  end if;
  if p_tur = 'hizli_zenginlesme' and p_user is not null and coalesce(p_tutar, 0) > 0 then
    select coalesce(sum(h.tutar), 0) into v from oyun.hesap_hareket h where h.user_id = p_user and h.tutar > 0 and h.tur = 'bagis' and h.zaman <= t;
    if v >= p_tutar * 0.5 then puan := puan + 20; ko := ko + 2; nd := array_append(nd, format('servetin %%%s''i başkalarından gelen hediye', least(100, round(100 * v / p_tutar)))); end if;
  end if;
  if p_user is not null then
    -- Aynı olayın ürettiği kardeş işaretler sayılmaz: yalnız dosya düzeyine çıkmış ya da cezayla bitmiş BAŞKA işaretler
    select count(*) into n from oyun.masak m
     where m.user_id = p_user and m.zaman between t - interval '7 days' and t - interval '1 hour' and m.tur not in ('ani_servet', 'kredi_sermaye', 'elle', p_tur)
       and m.id is distinct from p_haric and m.karsi_id is distinct from p_karsi
       and (m.durum in ('yeni', 'ihtar', 'el_koyuldu') or (m.durum = 'izleme' and coalesce(m.puan, 0) >= kapi));
    if n > 0 then puan := puan + least(20, n * 10); ko := ko + 1; nd := array_append(nd, format('7 günde başka kişilerle %s ayrı dosya düzeyi işaret', n)); end if;
    select count(distinct m.karsi_id) into n from oyun.masak m
     where m.user_id = p_user and m.karsi_id is not null and m.karsi_id is distinct from p_karsi and m.zaman between t - interval '7 days' and t
       and m.tur in ('buyuk_havale','yeni_hesap_aktarim','sik_aktarim','besleme_hesap','hesap_bosaltma') and m.id is distinct from p_haric;
    if n >= 3 then puan := puan + 10; ko := ko + 1; nd := array_append(nd, format('7 günde %s ayrı hesaptan büyük para almış', n + 1)); end if;
  end if;

  -- 5) Önemlilik: tutar ve hesap yaşı kanıt değildir, yalnız sıralamayı etkiler
  esik := e * case p_tur when 'ani_servet' then coalesce(a.masak_servet_esik, 1000000) when 'buyuk_devir' then coalesce(a.masak_devir_esik, 300000)
    when 'buyuk_kar_payi' then 500000 when 'cari_borc' then 250000 when 'yuksek_maas' then 50000 when 'parti_harcama' then coalesce(a.parti_masak_esik, 250000)
    when 'buyuk_sponsorluk' then 150000 else coalesce(a.masak_havale_esik, 150000) end;
  kat := coalesce(p_tutar, 0) / greatest(1, esik);
  if p_tur <> 'kredi_sermaye' then
    if kat >= 5 then puan := puan + 10; nd := array_append(nd, 'tutar sınırın 5 katından fazla'::text);
    elsif kat >= 2.5 then puan := puan + 5; nd := array_append(nd, 'tutar sınırın 2,5 katından fazla'::text); end if;
  end if;
  if p_tur not in ('yeni_hesap_aktarim', 'hizli_zenginlesme') and exists (select 1 from oyun.profiller where id in (p_user, p_karsi) and olusturma > t - interval '7 days') then
    puan := puan + 5; nd := array_append(nd, 'taraflardan birinin hesabı 7 günden yeni'::text);
  end if;

  puan := greatest(0, least(100, puan));
  -- KAPI: yeterli kanıt yoksa dosya açılmaz (İzleme'de kalır). Karşılıksız aktarım tek başına yetmez:
  -- ilişki, sicil ya da örüntü sınıfından en az bir kanıt daha gerekir (bağsız oyuncuya hediye yasak değildir).
  k := ki + greatest(kk, 0) + ks + ko;
  if (k < 2 or ki + ks + ko < 1) and puan >= kapi then
    puan := kapi - 1; nd := array_append(nd, 'ek kanıt yok: yalnız izleniyor'::text);
  end if;
  return jsonb_build_object('puan', puan, 'kanit', k, 'nedenler', to_jsonb(nd));
end $$;

create or replace function oyun.masak_karar_oneri(m oyun.masak)
returns jsonb language plpgsql stable security definer set search_path to '' as $$
declare t timestamptz := oyun.simdi(); e numeric := coalesce((select endeks from oyun.ulke where id = 1), 1);
        oz jsonb := '{}'::jsonb; bag text; davet boolean := false; gid numeric := 0; don numeric := 0; satin numeric := 0; net numeric := 0; asan numeric := 0; mevcut numeric := 0;
        sicil_el boolean := false; sicil_ihtar boolean := false; karar text := 'incele'; guven text := 'düşük'; tutar numeric; g text[] := '{}'; ad text[] := '{}';
        n int; n2 int; v numeric; baslik text;
begin
  if m.id is null or m.durum <> 'yeni' then return null; end if;
  if m.user_id is not null then
    mevcut := coalesce((select para from oyun.cuzdan where user_id = m.user_id), 0) + coalesce((select vadesiz from oyun.banka_musteri where user_id = m.user_id), 0);
    sicil_el := exists (select 1 from oyun.masak x where x.user_id = m.user_id and x.durum = 'el_koyuldu' and x.karar_zaman > t - interval '30 days' and x.id <> m.id);
    sicil_ihtar := exists (select 1 from oyun.masak x where x.user_id = m.user_id and x.durum = 'ihtar' and x.tur <> 'kredi_sermaye' and x.karar_zaman > t - interval '30 days' and x.id <> m.id);
  end if;
  if m.user_id is not null and m.karsi_id is not null then
    oz := oyun.masak_oz(m.user_id, m.karsi_id, t); bag := oyun.masak_bag(m.user_id, m.karsi_id);
    davet := coalesce((oz->>'davet')::boolean, false);
    gid := coalesce((oz->>'giden')::numeric, 0); don := coalesce((oz->>'donen')::numeric, 0); satin := coalesce((oz->>'satin')::numeric, 0);
    net := gid - don; asan := greatest(0, net - satin - 25000 * e);
  end if;

  if m.tur = 'elle' then
    karar := 'incele'; g := array_append(g, 'Dosyayı bir görevli açtı; açılış notundaki iddiayı mali dosyadan doğrula.'::text);
  elsif m.tur = 'takipte_aktarim' then
    karar := 'el_koy'; tutar := least(coalesce(m.tutar, 0), mevcut); guven := case when bag is not null or davet then 'yüksek' else 'orta' end;
    g := array_append(g, 'Kredi borcu takipteyken yapılan aktarım alacaklıdan mal kaçırmadır; aktarılan tutar geri alınmalı.'::text);
  elsif m.karsi_id is not null and m.tur in ('buyuk_havale','yeni_hesap_aktarim','sik_aktarim','besleme_hesap','hesap_bosaltma') then
    if bag = 'cihaz' and asan >= 10000 * e and don < gid * 0.1 then
      karar := 'el_koy'; tutar := asan; guven := 'yüksek';
      g := g || array['İki hesap aynı cihazdan kullanılmış.',
        format('30 günde %s ₺ tek yönlü aktarılmış, geri dönen %s ₺.', oyun.tl(gid), oyun.tl(don)),
        format('Verenin gerçek parayla satın aldığı tutar %s ₺. Kural: satın alınan + 25 bin ₺ serbest; aşan kısım %s ₺.', oyun.tl(satin), oyun.tl(asan))];
      if sicil_el then ad := array_append(ad, 'Bu oyuncuda 30 gün içinde ikinci el koyma olur: yedek hesabın kapatılması için Oyuncu Masası''na yaptırım talebi aç.'::text); end if;
    elsif (bag is not null or davet) and coalesce((oz->>'kazanc_aktarma')::boolean, false) and asan >= 10000 * e then
      if sicil_el or sicil_ihtar then
        karar := 'el_koy'; tutar := asan; guven := 'orta'; g := array_append(g, 'Aynı konuda daha önce uyarı/ceza almış; tekrar ediyor.'::text);
      else
        karar := 'ihtar'; guven := 'orta'; g := array_append(g, 'İlk tespit: önce ihtar, tekrarında aşan kısma el koyma.'::text);
      end if;
      g := g || array[format('Taraflar arasında %s var.', case when bag = 'cihaz' then 'ortak cihaz' when bag = 'ip' and davet then 'ortak bağlantı ve davet bağı' when bag = 'ip' then 'ortak internet bağlantısı' else 'davet bağı' end),
        format('Veren hiç para satın almamış; 30 günde kazandığının %%%s''i kadarını (%s ₺) bu hesaba aktarmış: besleme hesap görünümü.', least(999, coalesce((oz->>'kazanc_pay')::int, 100)), oyun.tl(gid))];
    elsif coalesce((oz->>'satin_karsilar')::boolean, false) then
      karar := 'temiz'; guven := 'yüksek';
      g := array_append(g, format('Veren %s ₺ değerinde parayı gerçek parayla satın almış; aktardığı %s ₺ kendi parası. Kendi parasını hediye etmek serbest.', oyun.tl(satin), oyun.tl(gid)));
    elsif coalesce((oz->>'karsilikli')::boolean, false) and bag is distinct from 'cihaz' then
      karar := 'temiz'; guven := 'orta';
      g := array_append(g, format('Para iki yönde akıyor (giden %s ₺, dönen %s ₺): ticaret ya da borç ilişkisi görünümü.', oyun.tl(gid), oyun.tl(don)));
    elsif bag is null and not davet and not sicil_el and not sicil_ihtar then
      karar := 'temiz'; guven := 'orta';
      g := array_append(g, 'Taraflar arasında ortak cihaz, ortak bağlantı ya da davet bağı yok; önceki ceza yok.'::text);
    else
      karar := 'incele';
      g := array_append(g, format('Bağ var ama tablo net değil: giden %s ₺, dönen %s ₺, verenin satın alması %s ₺.', oyun.tl(gid), oyun.tl(don), oyun.tl(satin)));
    end if;
  elsif m.tur = 'para_toplama' and m.user_id is not null then
    select count(*), count(*) filter (where b), coalesce(sum(tut) filter (where b), 0) into n, n2, v from (
      select x.g, sum(x.tutar) tut, (oyun.masak_bag(m.user_id, x.g) is not null
               or exists (select 1 from oyun.davet d where (d.davet_eden = m.user_id and d.davet_edilen = x.g) or (d.davet_eden = x.g and d.davet_edilen = m.user_id))) b
        from (select bt.gonderen g, bt.tutar from oyun.banka_transfer bt where bt.alici = m.user_id and bt.zaman between m.zaman - interval '24 hours' and m.zaman
              union all select sb.gonderen, sb.tutar from oyun.serbest_bagis_kayit sb where sb.alici_tur = 'oyuncu' and sb.alici_id = m.user_id::text and sb.zaman between m.zaman - interval '24 hours' and m.zaman) x
       group by x.g limit 40) z;
    if n2 >= 2 then
      karar := case when sicil_el or sicil_ihtar then 'el_koy' else 'ihtar' end; tutar := case when karar = 'el_koy' then v end; guven := 'orta';
      g := array_append(g, format('Para gönderen %s hesabın %s''i alıcıya bağlı (ortak cihaz, bağlantı ya da davet); bağlı hesaplardan gelen toplam %s ₺.', n, n2, oyun.tl(v)));
    else
      karar := 'temiz'; guven := 'orta'; g := array_append(g, format('Para gönderen %s hesabın alıcıyla bağı yok; bağış/destek kampanyası görünümü.', n));
    end if;
  elsif m.tur in ('ani_servet', 'buyuk_kar_payi', 'kredi_sermaye', 'parti_harcama', 'buyuk_devir', 'tekrarlayan_ticaret') and not sicil_el and not sicil_ihtar and bag is distinct from 'cihaz' then
    karar := 'temiz'; guven := 'orta'; g := array_append(g, 'Büyük ama olağan bir işlem türü; ilişki, karşılıksızlık ya da sicil kanıtı yok.'::text);
  else
    karar := 'incele';
    g := array_append(g, 'Bu türde karar, paranın kaynağına ve gittiği yere göre verilir; otomatik öneri üretilemedi.'::text);
  end if;

  -- Türe göre denetçi kontrol listesi
  ad := ad || case m.tur
    when 'sirket_bosaltma' then array['Paranın gittiği şirketin ortaklarına bak: kontrol eden kişiyle aynı mı?', 'Diğer ortakların payına düşen zarar kadar tutarı geri aldır (el koy).']
    when 'devir_oncesi_bosaltma' then array['Satış bedeli ile şirketin kasası + sermayesini karşılaştır.', 'Alıcı ile satıcı arasında bağ varsa satış görünümlü aktarımdır.']
    when 'buyuk_sponsorluk' then array['Sponsor şirket ile organizatör şirketin sahipleri aynı kişi ya da bağlı mı?', 'Etkinlik gerçekten yapıldı mı, bilet satışı var mı?']
    when 'yuksek_maas' then array['Çalışan ile patron arasında cihaz/davet bağı var mı?', 'Maaşın bir kısmı patrona geri dönmüş mü (mali dosya › giden aktarımlar)?']
    when 'cari_borc' then array['Çekilen borç geri ödeniyor mu? Diğer ortakların onayı var mı?']
    when 'ihale_kayirma' then array['İhaleyi veren makam ile kazanan arasında parti, şirket ortaklığı ya da cihaz bağı var mı?', 'Teklif sayısı ve ikinci teklifle fark ne kadar?']
    when 'muzayede_asiri' then array['Satıcı ile alıcı bağlı mı? Eserin geçmiş satış fiyatlarına bak.']
    when 'davet_suistimal' then array['Davet edilen hesaplar gerçekten oynuyor mu (son görülme, mesaj, işlem)?', 'Aynı cihazdan açıldıysa davet ödüllerini geri al.']
    when 'hizli_zenginlesme' then array['Mali dosya › gelir kalemleri: servet hediye mi, şirket kârı mı, satın alma mı?']
    when 'hesap_bosaltma' then array['Boşalan hesap ceza/engel öncesinde mi? Para kime gitti, o hesap bağlı mı?']
    else array[]::text[] end;
  if karar = 'incele' then ad := ad || array['Mali dosya ve para izini aç; paranın kaynağı ile son durağını doğrula.']; end if;
  if karar = 'el_koy' then
    tutar := greatest(0, round(coalesce(tutar, 0)));
    if tutar <= 0 then karar := 'ihtar'; tutar := null;
    elsif mevcut < tutar then ad := array_prepend(format('Hesapta şu an %s ₺ var; para kaçmadan önce "Para çıkışını durdur".', oyun.tl(mevcut)), ad); end if;
  end if;
  baslik := case karar when 'temiz' then 'Temiz' when 'ihtar' then 'İhtar ver' when 'el_koy' then format('El koy: %s ₺', oyun.tl(tutar)) else 'Elle incele' end;
  return jsonb_build_object('karar', karar, 'baslik', baslik, 'tutar', tutar, 'guven', guven, 'gerekce', to_jsonb(g), 'adimlar', to_jsonb(ad));
exception when others then
  return jsonb_build_object('karar', 'incele', 'baslik', 'Elle incele', 'guven', 'düşük', 'gerekce', jsonb_build_array('Öneri hesaplanamadı; dosyayı elle incele.'), 'adimlar', '[]'::jsonb);
end $$;

revoke all on function oyun.masak_oz(uuid, uuid, timestamptz), oyun.masak_karar_oneri(oyun.masak) from public, anon, authenticated;

-- masak_json: açık dosyalara karar önerisi eklenir (tanımın geri kalanına dokunulmaz; tekrar çalıştırılabilir)
do $$
declare d text;
begin
  d := pg_get_functiondef('oyun.masak_json(oyun.masak, oyun.profiller, boolean)'::regprocedure);
  if position('karar_oneri' in d) = 0 then
    d := replace(d, $q$'ana_id', m.ana_id,$q$, $q$'ana_id', m.ana_id, 'karar_oneri', case when not p_eski and m.durum = 'yeni' then oyun.masak_karar_oneri(m) end,$q$);
    if position('karar_oneri' in d) = 0 then raise exception 'masak_json içinde ana_id satırı bulunamadı'; end if;
    execute d;
  end if;
end $$;
