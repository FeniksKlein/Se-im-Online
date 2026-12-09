-- =====================================================================
--  09.12.2026 · 2026.12.09-23  DESTEKÇİLER ONUR LİSTESİ + PARTİ BÜYÜK BAĞIŞÇILARI LİSTESİ
--  İstek (Ercan): oyuna ve partilere (oyun içi satın almayla) en çok destek verenlerin listeleri görünür olsun.
--
--  · public.destekci_onur(): tüm zamanların destekçileri — Destekçiler Duvarı'na giren herkes (en yüksek kademe,
--    kaç ay duvarda kaldığı, ilk ay), Kurucu Destekçiler ve Destekçi Rozeti sahipleri, bu ayın duvarı.
--    Yasaklı hesaplar listelenmez. Tutar (gerçek para) hiçbir yerde gösterilmez; yalnız kademe ve ay sayısı.
--  · public.parti_bagiscilar(p_parti): Parti Kasasına Bağış yapanların parti içi sıralaması (oyun parası
--    toplamı ve bağış sayısı; unvanı süren işaretli). Herkese açık: partinin bağışçıları zaten parti kanalında duyurulur.
--  · Oyun avantajı yok; yalnız görünürlük. Tablolar küçük, önbellek gerekmez.
-- =====================================================================

create or replace function public.destekci_onur() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare v_ay text := oyun.m2_ay(oyun.simdi());
begin
  return jsonb_build_object(
    'ay', v_ay, 'ay_ad', oyun.m2_ay_yil(oyun.simdi()),
    'bu_ay', oyun.m2_duvar(v_ay),
    'duvar', (select coalesce(jsonb_agg(jsonb_build_object('kad', pr.kad, 'ad', oyun.m2_ad(pr.id), 'kademe', d.k, 'ay_sayi', d.n, 'ilk', d.ilk_ay,
                   'parti', (select jsonb_build_object('kisa', pa.kisa, 'renk', pa.renk) from oyun.partiler pa where pa.id = pr.parti_id))
                 order by d.k desc, d.n desc, d.ilk), '[]'::jsonb)
                from (select m.user_id, max(m.kademe) k, count(distinct m.ay) n, min(m.ay) ilk_ay, min(m.zaman) ilk from oyun.m2_destek m group by m.user_id) d
                join oyun.profiller pr on pr.id = d.user_id and not pr.yasakli),
    'kurucular', (select coalesce(jsonb_agg(jsonb_build_object('kad', pr.kad, 'ad', oyun.m2_ad(pr.id), 'zaman', h.z,
                   'parti', (select jsonb_build_object('kisa', pa.kisa, 'renk', pa.renk) from oyun.partiler pa where pa.id = pr.parti_id)) order by h.z), '[]'::jsonb)
                from (select user_id, min(zaman) z from oyun.oyuncu_hak where hak = 'kurucu' and aktif group by user_id) h
                join oyun.profiller pr on pr.id = h.user_id and not pr.yasakli),
    'destekciler', (select coalesce(jsonb_agg(jsonb_build_object('kad', pr.kad, 'ad', oyun.m2_ad(pr.id), 'zaman', h.z,
                   'parti', (select jsonb_build_object('kisa', pa.kisa, 'renk', pa.renk) from oyun.partiler pa where pa.id = pr.parti_id)) order by h.z), '[]'::jsonb)
                from (select user_id, min(zaman) z from oyun.oyuncu_hak where hak = 'destekci' and aktif group by user_id) h
                join oyun.profiller pr on pr.id = h.user_id and not pr.yasakli
               where not exists (select 1 from oyun.oyuncu_hak k where k.user_id = h.user_id and k.hak = 'kurucu' and k.aktif)));
end $$;
grant execute on function public.destekci_onur() to authenticated;

create or replace function public.parti_bagiscilar(p_parti bigint) returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare a numeric := (select greatest(bagis_tutar, 1) from oyun.m2_ayar where id = 1);
begin
  return jsonb_build_object('liste', (select coalesce(jsonb_agg(jsonb_build_object('kad', pr.kad, 'ad', oyun.m2_ad(pr.id), 'toplam', b.toplam,
            'adet', greatest(1, round(b.toplam / a))::int, 'unvan', b.bitis > oyun.simdi() and pr.parti_id = b.parti_id) order by b.toplam desc, b.bitis desc), '[]'::jsonb)
      from (select * from oyun.m2_bagisci where parti_id = p_parti and toplam > 0 order by toplam desc limit 20) b
      join oyun.profiller pr on pr.id = b.user_id and not pr.yasakli));
end $$;
grant execute on function public.parti_bagiscilar(bigint) to authenticated;
