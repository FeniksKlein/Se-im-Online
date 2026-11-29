-- 29.11.2026 — MASAK: Finans Masası kendi kararını geri alabilir / el konulan parayı (tamamen ya da kısmen) iade edebilir
-- İstek (Ercan): "MASAK yöneticileri yaptıkları işlemi iptal edebilsin veya el koydukları parayı geri verebilsin."
-- Kural:
--   * Kurucu her kararı geri alır (eskisi gibi).
--   * Finans Masası (ekonomi yetkisi) yalnız KENDİ verdiği kararı geri alır ya da iade eder; başka görevlinin kararı kurucuya kalır.
--   * Kendisiyle ilgili (taraf olduğu) dosyada işlem yok. Gerekçe en az 10 karakter. Hız freni: kararlarla birlikte dakikada en çok 6 işlem.
--   * Geri alınan karar: dosya yeniden incelemeye açılır, temiz kapanır ya da ihtar olarak kalır (para iade edilir, uyarı durur).
--   * Kısmi iade: el konulan tutarın bir kısmı iade edilir; tamamı iade edilirse dosya ihtar olarak kalır.
--   * Her işlem dosya geçmişine, moderatör kaydına yazılır; oyuncuya, kurucuya ve (başkasıysa) kararı verene bildirim gider.

create or replace function oyun.masak_geri_al_yetki(p oyun.profiller, m oyun.masak)
returns void language plpgsql set search_path to 'oyun', 'public', 'pg_temp' as $$
declare t timestamptz := oyun.simdi();
begin
  if coalesce(p.yonetici, false) then return; end if;
  if m.user_id = p.id or m.karsi_id = p.id then raise exception 'Çıkar çatışması: bu dosya seninle ilgili; işlem yapamazsın.'; end if;
  if m.karar_veren is distinct from p.id then
    raise exception 'Yalnız kendi verdiğin kararı geri alabilir ya da iade edebilirsin. Bu kararı % verdi; değişiklik için kurucuya yaz.', coalesce('Oyun Yöneticisi ' || oyun.mod_kod(m.karar_veren), oyun.kad(m.karar_veren), 'başka biri');
  end if;
  if (select count(*) from oyun.masak_gecmis g where g.yapan = p.id and (g.islem like 'karar_%' or g.islem in ('geri_al', 'iade')) and g.zaman > t - interval '60 seconds') >= 6 then
    raise exception 'Çok hızlı işlem yapıyorsun. Dakikada en çok 6 MASAK işlemi.';
  end if;
end $$;

create or replace function oyun.masak_iade_yap(m oyun.masak, p_tutar numeric, p_neden text, t timestamptz)
returns numeric language plpgsql set search_path to 'oyun', 'public', 'pg_temp' as $$
declare v_x numeric := least(round(coalesce(p_tutar, 0)), coalesce(m.el_koyulan, 0)); v_bn numeric; v_cz numeric;
begin
  if v_x <= 0 or m.user_id is null then return 0; end if;
  -- önce bankadan alınan kısım bankaya, kalanı cüzdana
  v_bn := least(coalesce(m.banka_el_koyulan, 0), v_x); v_cz := v_x - v_bn;
  if v_cz > 0 then perform oyun.para_islem(m.user_id, v_cz, 'iade', 'MASAK iadesi: ' || left(p_neden, 120), t); end if;
  if v_bn > 0 then
    update oyun.banka_musteri set vadesiz = vadesiz + v_bn where user_id = m.user_id;
    if found then perform oyun.banka_kayit(m.user_id, 'vadesiz', v_bn, 'MASAK iadesi: ' || left(p_neden, 120), t);
    else perform oyun.para_islem(m.user_id, v_bn, 'iade', 'MASAK iadesi: ' || left(p_neden, 120), t); end if;
  end if;
  update oyun.ulke set hazine = greatest(0, hazine - v_x / coalesce(oyun.pazar_tl_milyar(), 1000000)) where id = 1;
  update oyun.masak set el_koyulan = nullif(coalesce(el_koyulan, 0) - v_x, 0),
                        banka_el_koyulan = nullif(coalesce(banka_el_koyulan, 0) - v_bn, 0) where id = m.id;
  return v_x;
end $$;

create or replace function oyun.masak_islem_bildir(p oyun.profiller, m oyun.masak, p_metin text, t timestamptz)
returns void language plpgsql set search_path to 'oyun', 'public', 'pg_temp' as $$
declare r record; v_kim text := case when coalesce(p.yonetici, false) then 'Kurucu' else coalesce('Oyun Yöneticisi ' || oyun.mod_kod(p.id), p.kad) end;
begin
  if not coalesce(p.yonetici, false) then
    for r in select pr.id from oyun.profiller pr where pr.yonetici and not pr.yasakli limit 5 loop
      perform oyun.bildir(r.id, format('MASAK: %s %s (#%s · %s)', v_kim, p_metin, m.id, oyun.kad(m.user_id)), t);
    end loop;
  end if;
  if m.karar_veren is not null and m.karar_veren <> p.id then
    perform oyun.bildir(m.karar_veren, format('MASAK: #%s için verdiğin karar üzerinde işlem yapıldı — %s %s', m.id, v_kim, p_metin), t);
  end if;
end $$;

-- Kararı geri al (kurucu: her karar; Finans Masası: kendi kararı). Sonuç: yeni | temiz | ihtar
create or replace function public.masak_geri_al(p_id bigint, p_not text, p_sonuc text default 'yeni')
returns jsonb language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi'); m oyun.masak; t timestamptz := oyun.simdi(); g text := btrim(coalesce(p_not, ''));
        v_iade numeric := 0; v_kurucu boolean := coalesce(p.yonetici, false); v_durum text;
begin
  select * into m from oyun.masak where id = p_id for update;
  if m.id is null then raise exception 'Kayıt bulunamadı.'; end if;
  if m.durum = 'yeni' then raise exception 'Bu dosyada henüz karar yok.'; end if;
  if p_sonuc not in ('yeni', 'temiz', 'ihtar') then raise exception 'Sonuç yeni, temiz ya da ihtar olmalı.'; end if;
  if char_length(g) < 10 then raise exception 'Geri alma nedenini en az 10 karakterle yaz.'; end if;
  perform oyun.masak_geri_al_yetki(p, m);
  if p_sonuc = 'ihtar' and m.durum = 'temiz' then raise exception 'Temiz kararı ihtara çevrilemez; dosyayı yeniden incelemeye aç.'; end if;
  if p_sonuc = 'ihtar' and m.user_id is null then raise exception 'Bu kayıtta ihtar verilecek kişi yok.'; end if;
  v_durum := m.durum;
  if m.durum = 'el_koyuldu' and coalesce(m.el_koyulan, 0) > 0 and m.user_id is not null then
    v_iade := oyun.masak_iade_yap(m, m.el_koyulan, 'el koyma kararı kaldırıldı', t);
    perform oyun.bildir(m.user_id, format('MASAK: %s ₺ tutarındaki el koyma kararı kaldırıldı ve paranız iade edildi.%s', oyun.tl(v_iade),
      case p_sonuc when 'ihtar' then ' Ancak ihtar kaydı duruyor; tekrarlanırsa yeniden işlem yapılabilir.' else '' end), t);
    perform oyun.olay('adalet', format('MASAK, %s hakkındaki %s ₺ el koyma kararını kaldırdı; para iade edildi.', oyun.kad(m.user_id), oyun.tl(v_iade)), null, null, t);
  elsif m.durum = 'ihtar' and m.user_id is not null and p_sonuc <> 'ihtar' then
    perform oyun.bildir(m.user_id, 'MASAK: hakkınızdaki ihtar kararı kaldırıldı.', t);
  end if;
  insert into oyun.masak_gecmis(masak_id, islem, yapan, zaman, ayrinti)
    values (m.id, 'geri_al', p.id, t, jsonb_build_object('onceki_durum', m.durum, 'onceki_karar_veren', oyun.kad(m.karar_veren), 'onceki_not', m.karar_not,
            'iade', nullif(v_iade, 0), 'not', g, 'sonuc', p_sonuc));
  update oyun.masak set durum = p_sonuc,
    karar_veren = case when p_sonuc = 'yeni' then null else p.id end,
    karar_zaman = case when p_sonuc = 'yeni' then null else t end,
    karar_not = case when p_sonuc = 'yeni' then null
                     else left(case when v_kurucu then 'Kurucu kararı geri aldı: ' else 'Görevli kararını geri aldı: ' end || g, 300) end,
    el_koyulan = null, banka_el_koyulan = null, inceleyen = null, inceleme_zaman = null where id = m.id;
  perform oyun.masak_islem_bildir(p, m, format('kararı geri aldı (%s → %s)%s. Neden: %s', v_durum, p_sonuc,
    case when v_iade > 0 then ', ' || oyun.tl(v_iade) || ' ₺ iade edildi' else '' end, left(g, 160)), t);
  perform oyun.mod_log(p, 'masak_geri_al', oyun.kad(m.user_id), format('#%s %s → %s · %s', m.id, v_durum, p_sonuc, left(g, 200)));
  return jsonb_build_object('tamam', true, 'iade', v_iade, 'durum', p_sonuc);
end $$;

-- Kısmi ya da tam iade (karar el koyma olarak kalır; tamamı iade edilirse ihtara döner)
create or replace function public.masak_iade(p_id bigint, p_tutar numeric, p_not text)
returns jsonb language plpgsql security definer set search_path to 'oyun', 'public', 'pg_temp' as $$
declare p oyun.profiller := oyun.yetki_zorunlu('ekonomi'); m oyun.masak; t timestamptz := oyun.simdi(); g text := btrim(coalesce(p_not, ''));
        v_iade numeric; v_kalan numeric;
begin
  select * into m from oyun.masak where id = p_id for update;
  if m.id is null then raise exception 'Kayıt bulunamadı.'; end if;
  if m.durum <> 'el_koyuldu' or coalesce(m.el_koyulan, 0) <= 0 or m.user_id is null then raise exception 'Bu dosyada iade edilecek el konulmuş para yok.'; end if;
  if p_tutar is null or round(p_tutar) <= 0 then raise exception 'İade tutarını yaz.'; end if;
  if round(p_tutar) > m.el_koyulan then raise exception 'En fazla % ₺ iade edilebilir.', oyun.tl(m.el_koyulan); end if;
  if char_length(g) < 10 then raise exception 'İade nedenini en az 10 karakterle yaz.'; end if;
  perform oyun.masak_geri_al_yetki(p, m);
  v_iade := oyun.masak_iade_yap(m, p_tutar, g, t);
  v_kalan := m.el_koyulan - v_iade;
  if v_kalan <= 0 then
    update oyun.masak set durum = 'ihtar', karar_not = left(coalesce(karar_not, '') || ' · El konulan paranın tamamı iade edildi: ' || g, 300) where id = m.id;
  else
    update oyun.masak set karar_not = left(coalesce(karar_not, '') || format(' · %s ₺ iade: %s', oyun.tl(v_iade), g), 300) where id = m.id;
  end if;
  perform oyun.bildir(m.user_id, format('MASAK: el konulan paranızın %s ₺ kısmı iade edildi.%s Neden: %s', oyun.tl(v_iade),
    case when v_kalan > 0 then format(' El koyma %s ₺ olarak sürüyor.', oyun.tl(v_kalan)) else ' El koyma kalktı, ihtar kaydı duruyor.' end, g), t);
  perform oyun.olay('adalet', format('MASAK, %s hakkındaki el koyma kararında %s ₺ iade etti.', oyun.kad(m.user_id), oyun.tl(v_iade)), null, null, t);
  insert into oyun.masak_gecmis(masak_id, islem, yapan, zaman, ayrinti)
    values (m.id, 'iade', p.id, t, jsonb_build_object('iade', v_iade, 'kalan', greatest(v_kalan, 0), 'not', g));
  perform oyun.masak_islem_bildir(p, m, format('%s ₺ iade etti (kalan el koyma %s ₺). Neden: %s', oyun.tl(v_iade), oyun.tl(greatest(v_kalan, 0)), left(g, 160)), t);
  perform oyun.mod_log(p, 'masak_iade', oyun.kad(m.user_id), format('#%s %s ₺ iade · %s', m.id, v_iade, left(g, 200)));
  return jsonb_build_object('tamam', true, 'iade', v_iade, 'kalan', greatest(v_kalan, 0));
end $$;

revoke all on function oyun.masak_geri_al_yetki(oyun.profiller, oyun.masak) from public, anon, authenticated;
revoke all on function oyun.masak_iade_yap(oyun.masak, numeric, text, timestamptz) from public, anon, authenticated;
revoke all on function oyun.masak_islem_bildir(oyun.profiller, oyun.masak, text, timestamptz) from public, anon, authenticated;
revoke all on function public.masak_iade(bigint, numeric, text) from public, anon;
grant execute on function public.masak_iade(bigint, numeric, text) to authenticated;
grant execute on function public.masak_geri_al(bigint, text, text) to authenticated;

-- Listeye "geri alabilir" bayrağı (ekran düğmeyi buna göre gösterir)
create or replace function oyun.masak_json(m oyun.masak, p oyun.profiller, p_eski boolean default false)
returns jsonb language sql stable security definer set search_path to 'oyun', 'public', 'pg_temp' as $function$
  select jsonb_build_object('id', m.id, 'tur', case when p_eski then oyun.masak_tur_eski(m.tur) else m.tur end, 'tur_ad', oyun.masak_tur_ad(m.tur),
    'kad', oyun.kad(m.user_id), 'karsi', oyun.kad(m.karsi_id),
    'parti', (select kisa from oyun.partiler where id = m.parti_id), 'tutar', m.tutar,
    'aciklama', case when m.oneri_veren is not null and m.durum = 'yeni'
                     then format('Önceki öneri — %s, %s ₺ el koyma önerdi: %s', oyun.kad(m.oneri_veren), oyun.tl(m.oneri_tutar), coalesce(m.oneri_not, '')) || E'\n' || coalesce(m.aciklama, '')
                     else m.aciklama end,
    'oneri', case when m.oneri_veren is not null then jsonb_build_object('veren', oyun.kad(m.oneri_veren), 'tutar', m.oneri_tutar,
                   'not', m.oneri_not, 'zaman', m.oneri_zaman, 'benim', m.oneri_veren = p.id) end,
    'zaman', m.zaman, 'durum', m.durum, 'karar_not', m.karar_not, 'karar_veren', oyun.kad(m.karar_veren), 'karar_zaman', m.karar_zaman, 'el_koyulan', m.el_koyulan,
    'karar_benim', m.karar_veren = p.id,
    'geri_alabilir', m.durum <> 'yeni' and m.karar_veren is not null
                     and (coalesce(p.yonetici, false) or (m.karar_veren = p.id and m.user_id is distinct from p.id and m.karsi_id is distinct from p.id)),
    'para', (select para from oyun.cuzdan where user_id = m.user_id),
    'banka', (select vadesiz from oyun.banka_musteri where user_id = m.user_id),
    'karsi_para', (select para from oyun.cuzdan where user_id = m.karsi_id),
    'dondurulmus', m.user_id is not null and oyun.mod_kisit_aktif(m.user_id, 'mali'),
    'kapali', (select yasakli from oyun.profiller where id = m.user_id),
    'benimle_ilgili', (m.user_id = p.id or m.karsi_id = p.id),
    'risk', case when not p_eski and m.durum = 'yeni' then oyun.masak_risk(m.user_id) end,
    'inceleyen', case when m.inceleyen is not null and m.inceleme_zaman > oyun.simdi() - interval '30 minutes' then oyun.kad(m.inceleyen) end,
    'bende', (m.inceleyen = p.id and m.inceleme_zaman > oyun.simdi() - interval '30 minutes'),
    'gecmis', case when not p_eski then (select jsonb_agg(jsonb_build_object('islem', g.islem, 'yapan', oyun.kad(g.yapan), 'zaman', g.zaman, 'ayrinti', g.ayrinti) order by g.zaman desc)
                 from (select * from oyun.masak_gecmis where masak_id = m.id order by zaman desc limit 6) g) end,
    'bagli', (select jsonb_agg(oyun.kad(b)) from oyun.bagli_hesaplar(m.user_id) b),
    'son_gelirler', (select jsonb_agg(jsonb_build_object('tur', h.tur, 'tutar', h.tutar, 'aciklama', h.aciklama, 'zaman', h.zaman) order by h.zaman desc)
       from (select * from oyun.hesap_hareket where user_id = m.user_id and tutar > 0 order by zaman desc limit 8) h)) $function$;
