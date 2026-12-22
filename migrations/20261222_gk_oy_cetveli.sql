-- 22.12.2026 · GENEL KURUL: OY CETVELİ + DEVAM/ÖDENEK DURUMUM (2026.12.22-6)
-- Ercan ("Eklensinler"): (1) devamsızlığa ödenek kesintisi, (2) açık oylamalarda ad ad oy cetveli.
-- (1) Kesinti ZATEN VAR: oyun.vekil_devamsizlik (son 7 gün; yoklamada haftada 2 mazeret; kanun oylamalarına katılım) ×
--     oyun.duz('vekil_kesinti') (Meclis kanunla değiştirir) + disiplin kesintisi → oyun.vekil_kesinti_orani → makam maaşı.
--     İkinci bir ceza EKLENMEDİ (çifte kesinti olurdu); vekil kendi durumunu görsün diye okuma işlevi eklendi: gk_devam_durumum().
--     Buradaki sayım oyun.vekil_devamsizlik ile AYNI kuralı kullanır; o işlev değişirse burası da güncellenmeli.
-- (2) gk_oy_cetveli(birleşim): o birleşimin işaret oylamaları + gündemindeki kanun elektronik oylamaları (parti dökümüyle);
--     gk_oy_cetveli(birleşim, 'isaret'|'kanun', id): o oylamada kim ne oy verdi. Anayasa değişikliği gizli oyladır: ad verilmez.
-- Hepsi yalnız okuma; oyuncu verisine dokunmaz.

create or replace function public.gk_devam_durumum()
returns jsonb language plpgsql stable security definer set search_path to 'oyun', 'public', 'pg_temp' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); j jsonb;
begin
  if not exists (select 1 from oyun.makamlar m where m.user_id = p.id and m.tur = 'mv' and m.bit is null) then
    return jsonb_build_object('vekil', false);
  end if;
  with g as (select distinct b.gun from oyun.gk_birlesim b
              where b.acilis is not null and b.gun >= date '2026-12-05' and b.acilis <= t and b.acilis > t - interval '7 days'
                and (b.acilis + interval '1 hour') <= t
                and exists (select 1 from oyun.makamlar m where m.user_id = p.id and m.tur = 'mv' and m.bas <= b.acilis and (m.bit is null or m.bit > b.acilis))),
       ys as (select count(*) toplam,
                     count(*) filter (where not exists (select 1 from oyun.meclis_yoklama y where y.gun = g.gun and y.user_id = p.id)) kacan from g),
       k as (select k.id from oyun.kanunlar k
              where k.oy_bit <= t and k.oy_bit > t - interval '7 days' and k.durum not in ('geri_cekildi', 'gorusmede', 'oylamada')
                and exists (select 1 from oyun.kanun_oylari o where o.kanun_id = k.id and o.asama = 'ilk')
                and exists (select 1 from oyun.makamlar m where m.user_id = p.id and m.tur = 'mv' and m.bas <= k.oy_bas)),
       ks as (select count(*) toplam,
                     count(*) filter (where not exists (select 1 from oyun.kanun_oylari o where o.kanun_id = k.id and o.vekil = p.id and o.asama = 'ilk')) kacan from k)
  select jsonb_build_object('vekil', true, 'gun', 7, 'mazeret', 2,
    'birlesim', (select toplam from ys), 'yoklama_kacan', (select kacan from ys),
    'kanun', (select toplam from ks), 'kanun_kacan', (select kacan from ks),
    'kesinti', oyun.vekil_kesinti_orani(p.id, t), 'disiplin', oyun.gk_disiplin_kesinti(p.id, t),
    'devamsizlik', round(oyun.duz('vekil_kesinti') * oyun.vekil_devamsizlik(p.id, t), 1), 'azami', oyun.duz('vekil_kesinti'))
    into j;
  return j;
end $f$;

create or replace function public.gk_oy_cetveli(p_birlesim bigint, p_tur text default null, p_id bigint default null)
returns jsonb language plpgsql stable security definer set search_path to 'oyun', 'public', 'pg_temp' as $f$
declare p oyun.profiller := oyun.profilim(); b oyun.gk_birlesim; k oyun.kanunlar; o oyun.gk_oylama; j jsonb;
begin
  select * into b from oyun.gk_birlesim where id = p_birlesim;
  if b.id is null or b.acilis is null then raise exception 'Birleşim bulunamadı.'; end if;

  if p_id is null then
    return jsonb_build_object(
      'birlesim', jsonb_build_object('id', b.id, 'no', b.no, 'tur', b.tur, 'durum', b.durum, 'acilis', b.acilis),
      'isaret', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'baslik', x.baslik, 'konu', x.konu, 'durum', x.durum, 'zaman', x.bas,
                   'kabul', (select count(*) from oyun.gk_oy v where v.oylama_id = x.id and v.oy = 'kabul'),
                   'ret', (select count(*) from oyun.gk_oy v where v.oylama_id = x.id and v.oy = 'ret'),
                   'cekimser', (select count(*) from oyun.gk_oy v where v.oylama_id = x.id and v.oy = 'cekimser')) order by x.id)
                 from oyun.gk_oylama x where x.birlesim_id = b.id and x.durum <> 'iptal'), '[]'::jsonb),
      'kanun', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'no', x.no, 'baslik', x.baslik, 'durum', x.durum, 'gizli', x.tur = 'anayasa',
                   'suruyor', x.durum in ('oylamada', 'israr'),
                   'kabul', (select count(*) from oyun.kanun_oylari v where v.kanun_id = x.id and v.asama = 'ilk' and v.oy = 'kabul'),
                   'ret', (select count(*) from oyun.kanun_oylari v where v.kanun_id = x.id and v.asama = 'ilk' and v.oy = 'ret'),
                   'cekimser', (select count(*) from oyun.kanun_oylari v where v.kanun_id = x.id and v.asama = 'ilk' and v.oy = 'cekimser')) order by x.sira, x.id)
                 from (select distinct on (kk.id) kk.id, kk.no, kk.baslik, kk.durum, kk.tur, g.sira
                         from oyun.gk_gundem g join oyun.kanunlar kk on kk.id = g.ref_id
                        where g.birlesim_id = b.id and g.tur = 'kanun_oylama' order by kk.id, g.sira) x), '[]'::jsonb));
  end if;

  if p_tur = 'isaret' then
    select * into o from oyun.gk_oylama where id = p_id and birlesim_id = b.id;
    if o.id is null then raise exception 'Oylama bulunamadı.'; end if;
    select jsonb_build_object('tur', 'isaret', 'id', o.id, 'baslik', o.baslik, 'durum', o.durum, 'gizli', false,
      'oylar', coalesce(jsonb_agg(jsonb_build_object('ad', x.ad, 'il', x.il, 'kisa', x.kisa, 'oy', x.oy) order by x.oy, x.kisa nulls last, x.ad), '[]'::jsonb)) into j
    from (select coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad) ad, pa.kisa, v.oy,
                 (select i.ad from oyun.makamlar m join oyun.iller i on i.id = m.il_id where m.user_id = v.user_id and m.tur = 'mv' order by (m.bit is null) desc, m.bas desc limit 1) il
            from oyun.gk_oy v join oyun.profiller pr on pr.id = v.user_id left join oyun.partiler pa on pa.id = v.parti_id
           where v.oylama_id = o.id limit 700) x;
    return j;
  elsif p_tur = 'kanun' then
    select kk.* into k from oyun.kanunlar kk where kk.id = p_id
      and exists (select 1 from oyun.gk_gundem g where g.birlesim_id = b.id and g.tur = 'kanun_oylama' and g.ref_id = kk.id);
    if k.id is null then raise exception 'Oylama bulunamadı.'; end if;
    if k.tur = 'anayasa' then
      return jsonb_build_object('tur', 'kanun', 'id', k.id, 'baslik', k.baslik, 'durum', k.durum, 'gizli', true, 'oylar', '[]'::jsonb);
    end if;
    select jsonb_build_object('tur', 'kanun', 'id', k.id, 'no', k.no, 'baslik', k.baslik, 'durum', k.durum, 'gizli', false, 'suruyor', k.durum in ('oylamada', 'israr'),
      'oylar', coalesce(jsonb_agg(jsonb_build_object('ad', x.ad, 'il', x.il, 'kisa', x.kisa, 'oy', x.oy) order by x.oy, x.kisa nulls last, x.ad), '[]'::jsonb)) into j
    from (select coalesce(nullif(btrim(pr.ad_soyad), ''), pr.kad) ad, pa.kisa, v.oy,
                 (select i.ad from oyun.makamlar m join oyun.iller i on i.id = m.il_id where m.user_id = v.vekil and m.tur = 'mv' order by (m.bit is null) desc, m.bas desc limit 1) il
            from oyun.kanun_oylari v join oyun.profiller pr on pr.id = v.vekil left join oyun.partiler pa on pa.id = v.parti_id
           where v.kanun_id = k.id and v.asama = 'ilk' limit 700) x;
    return j;
  end if;
  raise exception 'Oylama türü geçersiz.';
end $f$;

revoke all on function public.gk_devam_durumum(), public.gk_oy_cetveli(bigint, text, bigint) from public, anon;
grant execute on function public.gk_devam_durumum(), public.gk_oy_cetveli(bigint, text, bigint) to authenticated;
