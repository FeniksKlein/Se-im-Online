-- =====================================================================
--  09.12.2026 · 2026.12.09-20  SİYASET MÜZESİ (Onur Galerisi) + PAYLAŞILABİLİR KARİYER KARTI
--  İstek (Ercan): önerilerden 3 (Siyaset Müzesi) ve 4 (kariyer kartı) — "hazırla yayına sok".
--
--  · Müze: Cumhurbaşkanları ve TBMM Başkanları galerisi (dönem, parti, görev süresi, CB'de seçildiği oy oranı),
--    "İlkler" (ilk kanun, ilk oyuncu partisi, ilk şirket, gazete, dernek, ilk anıt eser) ve "Rekorlar" (en yüksek oyla seçilen
--    CB, en uzun görev yapan CB, en çok kanun çıkaran, en çok vekillik dönemi, en çok seçim kazanan, en büyük hayırsever,
--    en kalabalık parti). Oyun hiç sıfırlanmadığı için tarih kalıcıdır. Yeni veri tutulmaz; var olan kayıtlardan hesaplanır.
--  · Yük: müze verisi 10 dakikalık önbellekten verilir (binlerce oyuncu aynı anda açsa da bir kez hesaplanır).
--  · Galeri tarihtir: makam sahibi sonradan yasaklansa da listede kalır (adı "hesap kapalı" notuyla). Rekor listelerinde
--    yasaklı hesaplar yer almaz.
--  · Kariyer kartı: oyuncunun makamları, seçim zaferleri, çıkardığı kanunlar, eserleri, rozetleri, kıdemi; görseli istemci çizer.
--    Kartta oyunun web adresi YOKTUR (kural); yalnız oyunun adı yazar.
-- =====================================================================

create table if not exists oyun.muze_onbellek (
  id int primary key,
  veri jsonb not null,
  zaman timestamptz not null
);
alter table oyun.muze_onbellek enable row level security;

-- Bir seçimi kazananın oy oranı (CB / CB 2. tur)
create or replace function oyun.muze_oy_orani(p_secim bigint, u uuid) returns numeric
language sql stable security definer set search_path = '' as $$
  select case when t.top > 0 then round(t.ben * 100.0 / t.top, 1) end
  from (select count(*) filter (where a.user_id = u) ben, count(*) top
          from oyun.oylar o join oyun.adaylar a on a.id = o.aday_id where o.secim_id = p_secim) t
$$;

create or replace function oyun.muze_kisi(u uuid) returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('kad', p.kad, 'ad', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad), 'kapali', p.yasakli,
           'parti', (select jsonb_build_object('kisa', pa.kisa, 'renk', pa.renk) from oyun.partiler pa where pa.id = p.parti_id))
  from oyun.profiller p where p.id = u
$$;

create or replace function oyun.muze_hesapla() returns jsonb
language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'zaman', oyun.simdi(),
    'cb', coalesce((select jsonb_agg(x order by x->>'bas') from (
        select oyun.muze_kisi(m.user_id) || jsonb_build_object('sira', row_number() over (order by m.bas, m.id), 'bas', m.bas, 'bit', m.bit,
                 'gun', greatest(0, floor(extract(epoch from (coalesce(m.bit, oyun.simdi()) - m.bas)) / 86400))::int,
                 'makam_parti', (select jsonb_build_object('kisa', pa.kisa, 'renk', pa.renk, 'ad', pa.ad) from oyun.partiler pa where pa.id = m.parti_id),
                 'oy_orani', case when m.secim_id is not null then oyun.muze_oy_orani(m.secim_id, m.user_id) end, 'gorevde', m.bit is null) x
          from oyun.makamlar m where m.tur = 'cb') z), '[]'::jsonb),
    'tbmm', coalesce((select jsonb_agg(x order by x->>'bas') from (
        select oyun.muze_kisi(m.user_id) || jsonb_build_object('sira', row_number() over (order by m.bas, m.id), 'bas', m.bas, 'bit', m.bit,
                 'gun', greatest(0, floor(extract(epoch from (coalesce(m.bit, oyun.simdi()) - m.bas)) / 86400))::int,
                 'makam_parti', (select jsonb_build_object('kisa', pa.kisa, 'renk', pa.renk, 'ad', pa.ad) from oyun.partiler pa where pa.id = m.parti_id),
                 'gorevde', m.bit is null) x
          from oyun.makamlar m where m.tur = 'tbmm') z), '[]'::jsonb),
    'ilkler', (select coalesce(jsonb_agg(i order by i->>'sira'), '[]'::jsonb) from (
        select jsonb_build_object('sira', '1', 'baslik', 'İlk yürürlüğe giren kanun', 'ne', k.baslik, 'zaman', coalesce(k.sonuc_at, k.teklif_at)) || jsonb_build_object('kisi', oyun.muze_kisi(k.teklif_eden)) i
          from (select * from oyun.kanunlar where durum = 'yururlukte' order by coalesce(sonuc_at, teklif_at), id limit 1) k
        union all
        select jsonb_build_object('sira', '2', 'baslik', 'Oyuncuların kurduğu ilk parti', 'ne', pa.ad || ' (' || pa.kisa || ')', 'zaman', pa.kurulus, 'kisi', oyun.muze_kisi(pa.kurucu))
          from (select * from oyun.partiler where not coalesce(sistem, false) and kurucu is not null order by kurulus, id limit 1) pa
        union all
        select jsonb_build_object('sira', '3', 'baslik', 'İlk şirket', 'ne', s.ad, 'zaman', s.kurulus, 'kisi', oyun.muze_kisi(s.kurucu))
          from (select * from oyun.sirketler where kurucu is not null order by kurulus, id limit 1) s
        union all
        select jsonb_build_object('sira', '4', 'baslik', 'İlk gazete', 'ne', g.ad, 'zaman', g.kurulus, 'kisi', oyun.muze_kisi(g.sahip))
          from (select * from oyun.oyuncu_gazeteleri where sahip is not null order by kurulus, id limit 1) g
        union all
        select jsonb_build_object('sira', '5', 'baslik', 'İlk dernek', 'ne', d.ad, 'zaman', d.kurulus, 'kisi', oyun.muze_kisi(d.kurucu))
          from (select * from oyun.dernekler where kurucu is not null order by kurulus, id limit 1) d
        union all
        select jsonb_build_object('sira', '6', 'baslik', 'Türkiye''nin ilk anıt eseri', 'ne', e.ad, 'zaman', e.zaman, 'kisi', oyun.muze_kisi(e.user_id))
          from (select * from oyun.hayir_eser where tur = 'anit' order by ulke_sira limit 1) e
        union all
        select jsonb_build_object('sira', '7', 'baslik', 'İlk seçilen belediye başkanı', 'ne', (select ad from oyun.iller where id = m.il_id) || ' Belediye Başkanı', 'zaman', m.bas, 'kisi', oyun.muze_kisi(m.user_id))
          from (select * from oyun.makamlar where tur = 'bel' order by bas, id limit 1) m
      ) q),
    'rekorlar', (select coalesce(jsonb_agg(r order by r->>'sira'), '[]'::jsonb) from (
        select jsonb_build_object('sira', '1', 'baslik', 'En yüksek oyla seçilen Cumhurbaşkanı', 'deger', '%' || replace(x.o::text, '.', ','), 'kisi', oyun.muze_kisi(x.user_id)) r
          from (select m.user_id, oyun.muze_oy_orani(m.secim_id, m.user_id) o from oyun.makamlar m join oyun.profiller p on p.id = m.user_id and not p.yasakli
                 where m.tur = 'cb' and m.secim_id is not null order by 2 desc nulls last limit 1) x where x.o is not null
        union all
        select jsonb_build_object('sira', '2', 'baslik', 'En uzun görev yapan Cumhurbaşkanı', 'deger', x.g || ' gün', 'kisi', oyun.muze_kisi(x.user_id))
          from (select m.user_id, sum(greatest(0, floor(extract(epoch from (coalesce(m.bit, oyun.simdi()) - m.bas)) / 86400)))::int g
                  from oyun.makamlar m join oyun.profiller p on p.id = m.user_id and not p.yasakli where m.tur = 'cb' group by m.user_id order by 2 desc limit 1) x
        union all
        select jsonb_build_object('sira', '3', 'baslik', 'En çok kanun çıkaran', 'deger', x.n || ' kanun', 'kisi', oyun.muze_kisi(x.teklif_eden))
          from (select k.teklif_eden, count(*) n from oyun.kanunlar k join oyun.profiller p on p.id = k.teklif_eden and not p.yasakli
                 where k.durum = 'yururlukte' group by k.teklif_eden order by 2 desc, min(k.id) limit 1) x
        union all
        select jsonb_build_object('sira', '4', 'baslik', 'En çok dönem milletvekilliği', 'deger', x.n || ' dönem', 'kisi', oyun.muze_kisi(x.user_id))
          from (select m.user_id, count(distinct oyun.mv_donem_no(m.secim_id, m.bas)) n from oyun.makamlar m join oyun.profiller p on p.id = m.user_id and not p.yasakli
                 where m.tur = 'mv' group by m.user_id order by 2 desc, min(m.bas) limit 1) x where x.n >= 2
        union all
        select jsonb_build_object('sira', '5', 'baslik', 'En çok seçim kazanan', 'deger', x.n || ' zafer', 'kisi', oyun.muze_kisi(x.user_id))
          from (select k.user_id, count(*) n from oyun.kazananlar k join oyun.profiller p on p.id = k.user_id and not p.yasakli
                 group by k.user_id order by 2 desc limit 1) x
        union all
        select jsonb_build_object('sira', '6', 'baslik', 'En büyük hayırsever', 'deger', oyun.tl(x.s) || ' ₺', 'kisi', oyun.muze_kisi(x.user_id))
          from (select b.user_id, sum(b.tutar) s from oyun.hayir_bagis b join oyun.profiller p on p.id = b.user_id and not p.yasakli
                 group by b.user_id order by 2 desc limit 1) x
        union all
        select jsonb_build_object('sira', '7', 'baslik', 'En kalabalık parti', 'deger', x.n || ' üye', 'ne', x.ad, 'renk', x.renk)
          from (select pa.ad, pa.renk, count(*) n from oyun.profiller p join oyun.partiler pa on pa.id = p.parti_id and not pa.kapali
                 where not p.yasakli group by pa.id, pa.ad, pa.renk order by 3 desc limit 1) x
      ) q),
    'sayilar', jsonb_build_object(
        'oyuncu', (select count(*) from oyun.profiller where not yasakli),
        'kanun', (select count(*) from oyun.kanunlar where durum = 'yururlukte'),
        'secim', (select count(*) from oyun.secimler where durum in ('tamam', 'sonuclandi')),
        'parti', (select count(*) from oyun.partiler where not kapali),
        'eser', (select count(*) from oyun.hayir_eser))
  )
$$;

create or replace function public.siyaset_muzesi()
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare v jsonb; z timestamptz;
begin
  select veri, zaman into v, z from oyun.muze_onbellek where id = 1;
  if v is null or z < now() - interval '10 minutes' then
    if pg_try_advisory_xact_lock(hashtext('muze_onbellek')) then
      v := oyun.muze_hesapla();
      insert into oyun.muze_onbellek (id, veri, zaman) values (1, v, now())
        on conflict (id) do update set veri = excluded.veri, zaman = excluded.zaman;
    elsif v is null then
      v := oyun.muze_hesapla();
    end if;
  end if;
  return v;
end $$;

-- ---------------------------------------------------------------------
-- Kariyer kartı
-- ---------------------------------------------------------------------
create or replace function public.kariyer_karti(p_kad text default null)
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare me oyun.profiller := oyun.profilim(); p oyun.profiller;
begin
  if p_kad is null or btrim(p_kad) = '' then p := me;
  else select * into p from oyun.profiller where lower(kad) = lower(btrim(p_kad));
  end if;
  if p.id is null or (p.yasakli and p.id is distinct from me.id) then raise exception 'Oyuncu bulunamadı.'; end if;
  return jsonb_build_object(
    'kad', p.kad, 'ad', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad),
    'benim', p.id = me.id,
    'parti', (select jsonb_build_object('ad', pa.ad, 'kisa', pa.kisa, 'renk', pa.renk) from oyun.partiler pa where pa.id = p.parti_id),
    'il', (select ad from oyun.iller where id = p.il_id),
    'kayit', p.olusturma,
    'kidem', oyun.kidem_puani(p.id),
    'simdiki', coalesce((select jsonb_agg(oyun.makam_ad(m.tur, m.il_id, m.bakanlik) order by m.bas) from oyun.makamlar m where m.user_id = p.id and m.bit is null), '[]'::jsonb),
    'gecmis', jsonb_build_object(
        'cb', (select count(*) from oyun.makamlar where user_id = p.id and tur = 'cb'),
        'tbmm', (select count(*) from oyun.makamlar where user_id = p.id and tur = 'tbmm'),
        'bakan', (select count(*) from oyun.makamlar where user_id = p.id and tur = 'bakan'),
        'mv', (select count(distinct oyun.mv_donem_no(secim_id, bas)) from oyun.makamlar where user_id = p.id and tur = 'mv'),
        'bel', (select count(*) from oyun.makamlar where user_id = p.id and tur = 'bel'),
        'gb', (select count(*) from oyun.partiler where gb = p.id) + (select count(*) from oyun.kazananlar k join oyun.secimler s on s.id = k.secim_id where k.user_id = p.id and s.tur = 'kurultay')),
    'zafer', (select count(*) from oyun.kazananlar where user_id = p.id),
    'kanun', (select count(*) from oyun.kanunlar where teklif_eden = p.id and durum = 'yururlukte'),
    'eser', (select count(*) from oyun.hayir_eser where user_id = p.id),
    'bagis', coalesce((select sum(tutar) from oyun.hayir_bagis where user_id = p.id), 0),
    'rozetler', coalesce((select jsonb_agg(x->>'ad') from (select x from jsonb_array_elements(oyun.rozetler(p.id)) x limit 12) z), '[]'::jsonb),
    'muze', (select count(*) from oyun.makamlar where user_id = p.id and tur in ('cb', 'tbmm')) > 0);
end $$;

revoke all on function public.siyaset_muzesi() from public, anon;
revoke all on function public.kariyer_karti(text) from public, anon;
grant execute on function public.siyaset_muzesi() to authenticated;
grant execute on function public.kariyer_karti(text) to authenticated;
