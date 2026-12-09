-- =====================================================================
--  09.12.2026 · 2026.12.09-21  SİYASET MÜZESİ: YENİ SALONLAR + ZİYARETÇİ SAYACI
--  İstek (Ercan): müze gerçek bir müze gibi olsun; Cumhurbaşkanları, Meclis Başkanları vb. salonlar, dikkat çeken konular.
--  Eklenen koleksiyon (var olan kayıtlardan, yeni oyun verisi tutulmaz):
--    · Genel Başkanlar Salonu: kurultaylarda seçilen genel başkanlar, parti parti (oy oranı, kurultay tarihi, katılım).
--    · Seçim Arşivi: tamamlanan Cumhurbaşkanlığı seçimleri (ilk 3 aday ve oy oranları, katılım) ve genel seçimler
--      (sandalye dağılımı, kullanılan oy).
--    · Kanunlar Salonu: yürürlüğe giren ilk 12 kanun (no, başlık, teklif eden, tarih) ve toplam.
--    · Müzenin açılış tarihi (ilk vatandaşın kaydı).
--  Ziyaretçi sayacı: oyuncu başına günde bir ziyaret; toplam sayaç ayrı satırda (tablo büyüse de sayım ucuz).
--  Önbellek aynı (10 dk); ziyaret sayısı her açılışta canlı eklenir.
-- =====================================================================

create table if not exists oyun.muze_ziyaret (
  gun date not null,
  user_id uuid not null,
  primary key (gun, user_id)
);
alter table oyun.muze_ziyaret enable row level security;
create table if not exists oyun.muze_sayac (
  id int primary key,
  toplam bigint not null default 0
);
alter table oyun.muze_sayac enable row level security;
insert into oyun.muze_sayac (id, toplam) values (1, 0) on conflict do nothing;

create or replace function oyun.muze_salonlar() returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'acilis', (select min(olusturma) from oyun.profiller),
    'genel_baskanlar', coalesce((select jsonb_agg(z order by z->>'parti_sira') from (
        select jsonb_build_object('parti_sira', lpad(pa.id::text, 8, '0'), 'parti', jsonb_build_object('ad', pa.ad, 'kisa', pa.kisa, 'renk', pa.renk, 'kapali', pa.kapali),
                 'liste', jsonb_agg(oyun.muze_kisi(k.user_id) || jsonb_build_object('tarih', coalesce(s.goreve_bas, s.sonuc_at), 'oy_orani', oyun.muze_oy_orani(s.id, k.user_id),
                            'katilim', (select count(*) from oyun.oylar o where o.secim_id = s.id), 'aday', (select count(*) from oyun.adaylar a where a.secim_id = s.id),
                            'gorevde', pa.gb = k.user_id) order by coalesce(s.goreve_bas, s.sonuc_at))) z
          from oyun.secimler s join oyun.kazananlar k on k.secim_id = s.id join oyun.partiler pa on pa.id = s.hedef_parti_id
         where s.tur = 'kurultay' and s.durum in ('tamam', 'sonuclandi')
         group by pa.id, pa.ad, pa.kisa, pa.renk, pa.kapali) q), '[]'::jsonb),
    'cb_secimleri', coalesce((select jsonb_agg(z order by z->>'tarih') from (
        select jsonb_build_object('tur', s.tur, 'tarih', s.sonuc_at, 'katilim', t.top,
                 'adaylar', (select jsonb_agg(a2 order by (a2->>'oy')::int desc) from (
                     select oyun.muze_kisi(a.user_id) || jsonb_build_object('oy', count(o.aday_id), 'oran', case when t.top > 0 then round(count(o.aday_id) * 100.0 / t.top, 1) end,
                              'kazandi', exists (select 1 from oyun.kazananlar k where k.secim_id = s.id and k.user_id = a.user_id),
                              'aday_parti', (select jsonb_build_object('kisa', pa.kisa, 'renk', pa.renk) from oyun.partiler pa where pa.id = a.parti_id)) a2
                       from oyun.adaylar a left join oyun.oylar o on o.aday_id = a.id and o.secim_id = s.id
                      where a.secim_id = s.id group by a.id, a.user_id, a.parti_id order by count(o.aday_id) desc limit 3) y)) z
          from oyun.secimler s cross join lateral (select count(*) top from oyun.oylar o where o.secim_id = s.id) t
         where s.tur in ('cb', 'cb2') and s.durum in ('tamam', 'sonuclandi')) q), '[]'::jsonb),
    'genel_secimler', coalesce((select jsonb_agg(z order by z->>'tarih') from (
        select jsonb_build_object('tarih', s.sonuc_at, 'katilim', (select count(*) from oyun.oylar o where o.secim_id = s.id),
                 'sandalye', (select count(*) from oyun.kazananlar k where k.secim_id = s.id),
                 'dagilim', (select jsonb_agg(d order by (d->>'n')::int desc) from (
                     select jsonb_build_object('kisa', coalesce(pa.kisa, 'Bağımsız'), 'renk', coalesce(pa.renk, '#8a94b0'), 'n', count(*)) d
                       from oyun.kazananlar k left join oyun.partiler pa on pa.id = k.parti_id where k.secim_id = s.id
                      group by pa.kisa, pa.renk order by count(*) desc limit 8) y)) z
          from oyun.secimler s where s.tur = 'mv' and s.durum in ('tamam', 'sonuclandi')) q), '[]'::jsonb),
    'kanunlar', jsonb_build_object(
        'toplam', (select count(*) from oyun.kanunlar where durum = 'yururlukte'),
        'ilk', coalesce((select jsonb_agg(z order by (z->>'sira')::int) from (
            select jsonb_build_object('sira', row_number() over (order by coalesce(k.sonuc_at, k.teklif_at), k.id), 'no', k.no, 'baslik', k.baslik,
                     'tarih', coalesce(k.sonuc_at, k.teklif_at), 'kisi', oyun.muze_kisi(k.teklif_eden)) z
              from oyun.kanunlar k where k.durum = 'yururlukte' order by coalesce(k.sonuc_at, k.teklif_at), k.id limit 12) q), '[]'::jsonb))
  )
$$;

create or replace function public.siyaset_muzesi()
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v jsonb; z timestamptz; u uuid := auth.uid(); v_gun date := (now() at time zone 'Europe/Istanbul')::date; yeni int := 0;
begin
  select veri, zaman into v, z from oyun.muze_onbellek where id = 1;
  if v is null or z < now() - interval '10 minutes' or not (v ? 'kanunlar') then
    if pg_try_advisory_xact_lock(hashtext('muze_onbellek')) then
      v := oyun.muze_hesapla() || oyun.muze_salonlar();
      insert into oyun.muze_onbellek (id, veri, zaman) values (1, v, now())
        on conflict (id) do update set veri = excluded.veri, zaman = excluded.zaman;
    elsif v is null or not (v ? 'kanunlar') then
      v := oyun.muze_hesapla() || oyun.muze_salonlar();
    end if;
  end if;
  if u is not null then
    insert into oyun.muze_ziyaret (gun, user_id) values (v_gun, u) on conflict do nothing;
    get diagnostics yeni = row_count;
    if yeni > 0 then update oyun.muze_sayac set toplam = toplam + 1 where id = 1; end if;
  end if;
  return v || jsonb_build_object('ziyaret', jsonb_build_object(
    'bugun', (select count(*) from oyun.muze_ziyaret where muze_ziyaret.gun = v_gun),
    'toplam', (select toplam from oyun.muze_sayac where id = 1)));
end $$;

revoke all on function public.siyaset_muzesi() from public, anon;
grant execute on function public.siyaset_muzesi() to authenticated;
