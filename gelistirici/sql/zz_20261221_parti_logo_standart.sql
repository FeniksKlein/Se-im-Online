-- =====================================================================
--  21.12.2026 · PARTİ LOGOSU STANDARDI — geçiş kuralı
--  Ekran tarafı (parti_logo.js, canlı paket 2026.12.21-6): yüklenen logo kutuyu tam doldurur ve yükleme
--  "kırp ve yerleştir" ekranından geçer. Standarttan ÖNCE onaylanmış logolar küçük/boşluklu kalmış olabilir;
--  genel başkanları 3 günlük beklemeye ve o günkü gönderim sayısına takılmadan logoyu bir kez yeniden
--  yerleştirip gönderebilsin diye:
--    • oyun.parti_logo_ayar.standart_at: standardın başladığı an.
--    • Bekleme (bekleme_gun) yalnız standart_at'ten SONRA onaylanan logo için işler.
--    • Günlük gönderim sayısına standart_at'ten önceki gönderimler girmez.
--  Yeni başvuru yine moderatör onayına gider. Oyuncu verisini değiştirmez. Tekrar çalıştırmak güvenlidir.
-- =====================================================================
alter table oyun.parti_logo_ayar add column if not exists standart_at timestamptz;
update oyun.parti_logo_ayar set standart_at = timestamptz '2026-12-22 00:30:00+03' where standart_at is null;

create or replace function public.parti_logo_durum(p_parti bigint)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); pa oyun.partiler; a oyun.parti_logo_ayar; v_gb boolean; v_son oyun.parti_logo;
        v_bek oyun.parti_logo; v_kabul timestamptz; v_say int; v_engel text;
begin
  select * into pa from oyun.partiler where id = p_parti;
  if pa.id is null then raise exception 'Parti bulunamadı.'; end if;
  select * into a from oyun.parti_logo_ayar limit 1;
  v_gb := pa.gb is not distinct from p.id and not pa.kapali;
  select * into v_bek from oyun.parti_logo where parti_id = pa.id and durum in ('yukleniyor', 'bekliyor') order by id desc limit 1;
  select * into v_son from oyun.parti_logo where parti_id = pa.id and durum in ('kabul', 'ret', 'kaldirildi') order by id desc limit 1;
  -- bekleme yalnız şu anda kullanılan onaylı logo için (kaldırılan logodan sonra hemen yenisi gönderilebilir)
  -- ve yalnız logo standardından (standart_at) sonra onaylananlar için: eskiler bir kez yeniden yerleştirilebilir
  select max(karar_at) into v_kabul from oyun.parti_logo
   where parti_id = pa.id and durum = 'kabul' and karar_at >= coalesce(a.standart_at, '-infinity'::timestamptz);
  select count(*) into v_say from oyun.parti_logo
   where parti_id = pa.id and gonderim_at > greatest(now() - interval '24 hours', coalesce(a.standart_at, '-infinity'::timestamptz));
  v_engel := case
    when not coalesce(a.acik, true) then 'Logo yükleme şu anda kapalı.'
    when not v_gb then 'Logoyu yalnız görevdeki genel başkan yükleyebilir.'
    when v_bek.durum = 'bekliyor' then 'Gönderdiğin logo moderatör incelemesinde.'
    when v_say >= coalesce(a.gunluk_limit, 3) then format('24 saatte en çok %s logo gönderilebilir; biraz sonra yeniden dene.', coalesce(a.gunluk_limit, 3))
    when v_kabul is not null and v_kabul > now() - make_interval(days => coalesce(a.bekleme_gun, 3)) and oyun.logo_mu(pa.amblem)
      then format('Logo yeni onaylandı; yeni logo %s tarihinden sonra gönderilebilir.', to_char((v_kabul + make_interval(days => coalesce(a.bekleme_gun, 3))) at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI'))
  end;
  return jsonb_build_object(
    'gb_miyim', v_gb, 'acik', coalesce(a.acik, true), 'bayt', coalesce(a.bayt, 1048576),
    'logo_var', oyun.logo_mu(pa.amblem), 'amblem', pa.amblem, 'renk', pa.renk, 'kisa', pa.kisa, 'ad', pa.ad,
    'onceki_amblem', oyun.logo_onceki_amblem(pa.id),
    'gonderebilir', v_engel is null, 'engel', v_engel,
    'bekleyen', case when v_bek.durum = 'bekliyor' then jsonb_build_object('id', v_bek.id, 'yol', v_bek.yol, 'zaman', v_bek.gonderim_at) end,
    'son', case when v_gb and v_son.id is not null then jsonb_build_object('durum', v_son.durum, 'neden', v_son.neden, 'zaman', v_son.karar_at, 'yol', v_son.yol) end);
end $$;
