-- =====================================================================
--  06.12.2026 · 2026.12.06-5  DERNEĞE BAĞIŞ DAHA GÖRÜNÜR
--  İstek (Ercan): "Derneklere bağış yapma ekle" → seçimi: "Bağış düğmesi daha görünür olsun".
--  Bağışın kendisi zaten vardı (public.dernek_bagis, en az 100 ₺, cüzdandan dernek kasasına).
--  Bu dosya yalnız OKUMA amaçlı bir özet ekler; para hareketine ve eski RPC'lere dokunmaz.
--
--  public.dernek_bagis_ozet(p_dernek bigint default null) → jsonb
--    · p_dernek verilirse: derneğin adı, kasası, toplam bağış, bağışçı sayısı, son 7 gün,
--      en çok bağış yapan 10 kişi (bağış + kampanya bağışı), son 5 bağış, oyuncunun cüzdanı ve kendi toplamı.
--    · verilmezse (Dernekler ana ekranı): son 7 günde en çok bağış alan 5 dernek, en cömert 5 bağışçı,
--      oyuncunun cüzdanı, bağış yapılabilecek açık dernekler (ad/alan/merkez, en çok 300).
--  Yük: dernek_hareket (dernek_id, zaman) ve (tur, zaman) dizinleri; her sorgu limitli.
-- =====================================================================

create index if not exists dernek_hareket_dernek_tur_idx on oyun.dernek_hareket (dernek_id, tur, zaman desc);
create index if not exists dernek_hareket_tur_zaman_idx on oyun.dernek_hareket (tur, zaman desc);

create or replace function public.dernek_bagis_ozet(p_dernek bigint default null)
returns jsonb
language plpgsql
stable
security definer
set search_path to ''
as $function$
declare
  p oyun.profiller := oyun.profilim();
  t timestamptz := oyun.simdi();
  d oyun.dernekler;
  cuzdan numeric;
begin
  if p.id is null then raise exception 'Giriş yapmalısın.'; end if;
  select c.para into cuzdan from oyun.cuzdan c where c.user_id = p.id;

  if p_dernek is not null then
    select * into d from oyun.dernekler where id = p_dernek;
    if d.id is null then raise exception 'Dernek bulunamadı.'; end if;
    return jsonb_build_object(
      'id', d.id, 'ad', d.ad, 'kapali', d.kapali,
      'cuzdan', coalesce(cuzdan, 0), 'en_az', 100,
      'toplam', coalesce((select sum(h.tutar) from oyun.dernek_hareket h
                 where h.dernek_id = d.id and h.tur in ('bagis','kampanya_bagis')), 0),
      'bagisci', (select count(distinct h.user_id) from oyun.dernek_hareket h
                 where h.dernek_id = d.id and h.tur in ('bagis','kampanya_bagis')),
      'hafta', coalesce((select sum(h.tutar) from oyun.dernek_hareket h
                 where h.dernek_id = d.id and h.tur in ('bagis','kampanya_bagis') and h.zaman > t - interval '7 days'), 0),
      'benim', coalesce((select sum(h.tutar) from oyun.dernek_hareket h
                 where h.dernek_id = d.id and h.tur in ('bagis','kampanya_bagis') and h.user_id = p.id), 0),
      'liste', coalesce((select jsonb_agg(jsonb_build_object('kad', pr.kad, 'ad', oyun.gorunen_ad(pr.id), 'tutar', z.tutar, 'adet', z.adet) order by z.tutar desc)
                 from (select h.user_id, sum(h.tutar) tutar, count(*) adet from oyun.dernek_hareket h
                       where h.dernek_id = d.id and h.tur in ('bagis','kampanya_bagis') and h.user_id is not null
                       group by h.user_id order by sum(h.tutar) desc limit 10) z
                 join oyun.profiller pr on pr.id = z.user_id), '[]'::jsonb),
      'son', coalesce((select jsonb_agg(jsonb_build_object('kad', pr.kad, 'ad', oyun.gorunen_ad(pr.id), 'tutar', z.tutar, 'zaman', z.zaman) order by z.zaman desc)
                 from (select h.user_id, h.tutar, h.zaman from oyun.dernek_hareket h
                       where h.dernek_id = d.id and h.tur in ('bagis','kampanya_bagis') and h.user_id is not null
                       order by h.zaman desc limit 5) z
                 join oyun.profiller pr on pr.id = z.user_id), '[]'::jsonb));
  end if;

  return jsonb_build_object(
    'cuzdan', coalesce(cuzdan, 0), 'en_az', 100,
    'dernekler', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'ad', x.ad, 'alan', x.alan,
                   'merkez', (select i.ad from oyun.iller i where i.id = x.merkez_il),
                   'uye', (select count(*) from oyun.dernek_uyeler u where u.dernek_id = x.id)) order by x.ad)
                 from (select * from oyun.dernekler where not kapali order by id limit 300) x), '[]'::jsonb),
    'one_cikan', coalesce((select jsonb_agg(jsonb_build_object('id', dd.id, 'ad', dd.ad, 'tutar', z.tutar, 'kisi', z.kisi) order by z.tutar desc)
                 from (select h.dernek_id, sum(h.tutar) tutar, count(distinct h.user_id) kisi from oyun.dernek_hareket h
                       where h.tur in ('bagis','kampanya_bagis') and h.zaman > t - interval '7 days'
                       group by h.dernek_id order by sum(h.tutar) desc limit 5) z
                 join oyun.dernekler dd on dd.id = z.dernek_id and not dd.kapali), '[]'::jsonb),
    'comertler', coalesce((select jsonb_agg(jsonb_build_object('kad', pr.kad, 'ad', oyun.gorunen_ad(pr.id), 'tutar', z.tutar) order by z.tutar desc)
                 from (select h.user_id, sum(h.tutar) tutar from oyun.dernek_hareket h
                       where h.tur in ('bagis','kampanya_bagis') and h.zaman > t - interval '7 days' and h.user_id is not null
                       group by h.user_id order by sum(h.tutar) desc limit 5) z
                 join oyun.profiller pr on pr.id = z.user_id), '[]'::jsonb));
end $function$;

revoke all on function public.dernek_bagis_ozet(bigint) from public, anon;
grant execute on function public.dernek_bagis_ozet(bigint) to authenticated;
