-- =====================================================================
--  22.12.2026 · ŞİRKET MASASI (sirket_masasi, sirket_kapat_onizle, sirket_toplu)
--  İstek (Ercan): şirket sahipleri tek ya da birden çok şirketini çok basit, yönlendiren tek ekrandan
--  yönetsin; gerekirse toplu karar alsın; şirketini doğrudan kapatabilsin.
--
--  Bu dosya PARA HESABINI DEĞİŞTİRMEZ. Şirket kapatma hâlâ genel kurul tasfiyesidir
--  (public.genel_kurul_ac(...,'tasfiye') → oyun.genel_kurul_kapat): payı %75 ve üstü olan için
--  önerge açıldığı anda kabul edilir, altındaysa 24 saatlik oylama açılır. Eklenenler:
--    1) public.sirket_masasi()            — bütün şirketlerim tek çağrıda (durum, tahmini kazanç, şubeler, dükkânlar)
--    2) public.sirket_kapat_onizle(id)    — kapatmadan önce engeller + hesap dökümü (yalnız okur)
--    3) public.sirket_toplu(...)          — birden çok şirkette tek onayla: kâr payı çek / para koy / zarardaki şubeleri kapat
--    4) Tasfiye kapısı (tetikleyici)      — borcu varlığından fazla şirket ve mevduatı duran banka gönüllü tasfiye edilemez;
--                                           kapanıştan önceki 48 saatte kasaya büyük para konduysa MASAK'a düşer
--    5) Kuruluş koruması istisnası        — son 30 günde şirketini kendi isteğiyle kapatanın yeni şirketinde
--                                           7 günlük "işletme zararı yazılmaz" koruması uygulanmaz
--  Tekrar çalıştırmak güvenlidir. Oyuncu verisini değiştirmez.
-- =====================================================================

-- ───────────────────────── tablolar ─────────────────────────
create unlogged table if not exists oyun.sm_tahmin_onbellek (
  sirket_id bigint primary key,
  zaman timestamptz not null,
  veri jsonb not null
);
create table if not exists oyun.sm_kapanis (
  id bigserial primary key,
  sirket_id bigint not null,
  user_id uuid not null,
  zaman timestamptz not null default now()
);
create index if not exists sm_kapanis_user_zaman on oyun.sm_kapanis (user_id, zaman);
create table if not exists oyun.sm_koruma_yok (
  sirket_id bigint primary key,
  zaman timestamptz not null default now()
);
create table if not exists oyun.sm_toplu_kayit (
  id bigserial primary key,
  user_id uuid not null,
  eylem text not null,
  zaman timestamptz not null default now(),
  sonuc jsonb
);
create index if not exists sm_toplu_kayit_user_zaman on oyun.sm_toplu_kayit (user_id, zaman);
alter table oyun.sm_tahmin_onbellek enable row level security;
alter table oyun.sm_kapanis enable row level security;
alter table oyun.sm_koruma_yok enable row level security;
alter table oyun.sm_toplu_kayit enable row level security;
revoke all on oyun.sm_tahmin_onbellek, oyun.sm_kapanis, oyun.sm_koruma_yok, oyun.sm_toplu_kayit from public, anon, authenticated;

-- ───────────────────────── tahmin (10 dakikalık önbellek) ─────────────────────────
-- pazar_tahmin şubeli şirkette 50-200 ms sürer; Masa her açılışta bütün şirketler için istemesin.
create or replace function oyun.sm_tahmin(p_sirket bigint) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare v jsonb; h jsonb;
begin
  select o.veri into v from oyun.sm_tahmin_onbellek o
   where o.sirket_id = p_sirket and o.zaman > clock_timestamp() - interval '10 minutes';
  if found then return v; end if;
  if not exists (select 1 from oyun.pazar_sirket ps where ps.sirket_id = p_sirket) then return null; end if;
  begin
    h := oyun.pazar_tahmin(p_sirket);
    if h is null then return null; end if;
    v := jsonb_build_object(
      'net', (h->>'net')::numeric, 'gunluk_net', (h->>'gunluk_net')::numeric,
      'subeler', coalesce((select jsonb_agg(jsonb_build_object('id', (x->>'id')::bigint, 'net', (x->>'tahmini_net')::numeric))
                             from jsonb_array_elements(case when jsonb_typeof(h->'sube_detaylar') = 'array' then h->'sube_detaylar' else '[]'::jsonb end) x), '[]'::jsonb));
  exception when others then return null;
  end;
  begin
    insert into oyun.sm_tahmin_onbellek (sirket_id, zaman, veri) values (p_sirket, clock_timestamp(), v)
    on conflict (sirket_id) do update set zaman = excluded.zaman, veri = excluded.veri;
  exception when others then null;
  end;
  return v;
end $$;

-- ───────────────────────── tasfiye hesabı (yalnız okur; genel_kurul_kapat ile AYNI formüller) ─────────────────────────
create or replace function oyun.sm_tasfiye_hesap(p_sirket bigint) returns jsonb
language sql stable security definer set search_path to '' as $$
  with a as (
    select s.kasa,
      floor(0.9 * (coalesce((select sum(u.adet * u.maliyet_birim) from oyun.eko_urun_stok u where u.sirket_id = s.id and u.adet > 0), 0)
                 + coalesce((select sum(n.adet * n.alis_ortalama) from oyun.npc_stok n where n.sirket_id = s.id and n.adet > 0), 0))) stok,
      coalesce((select sum(floor(0.9 * ar.fiyat)) from oyun.eko_arsalar ar
                 where ar.sahibi_sirket = s.id and ar.durum = 'satildi'
                   and not exists (select 1 from oyun.eko_yapilar y where y.arsa_id = ar.id)), 0) arsa,
      coalesce((select sum(floor(0.9 * least(b.satis_fiyati, y.maliyet / greatest(1, y.daire_sayisi + y.dukkan_sayisi))))
                  from oyun.eko_bolumler b join oyun.eko_yapilar y on y.id = b.yapi_id
                 where y.sirket_id = s.id and b.sahibi is null and b.satildi is null), 0)
      + coalesce((select sum(floor(0.9 * pr.maliyet * pr.kalan / greatest(1, pr.toplam))) from oyun.eko_projeler pr
                   where pr.sirket_id = s.id and pr.kalan > 0), 0) tasinmaz,
      coalesce(oyun.sube_tasfiye_degeri(s.id), 0) sube,
      coalesce(oyun.yatirim_kredisi_borc(s.id), 0) kredi
    from oyun.sirketler s where s.id = p_sirket)
  select jsonb_build_object('kasa', a.kasa, 'stok', a.stok, 'arsa', a.arsa, 'tasinmaz', a.tasinmaz, 'sube', a.sube, 'kredi', a.kredi,
           'ham', a.kasa + a.stok + a.arsa + a.tasinmaz + a.sube - a.kredi,
           'havuz', greatest(0, a.kasa + a.stok + a.arsa + a.tasinmaz + a.sube - a.kredi))
  from a
$$;

-- ───────────────────────── tasfiye kapısı ─────────────────────────
create or replace function oyun.sm_tasfiye_kapi() returns trigger
language plpgsql security definer set search_path to '' as $$
declare s oyun.sirketler; h jsonb; v_yat numeric; t timestamptz := oyun.simdi();
begin
  if new.tur <> 'tasfiye' then return new; end if;
  select * into s from oyun.sirketler where id = new.sirket_id;
  if s.id is null then return new; end if;
  if s.sektor = 'banka' and exists (select 1 from oyun.banka_mevduat m where m.banka_id = s.id and not m.kapandi) then
    raise exception 'Bankada müşterilerin mevduatı duruyor. Mevduatlar ödenip kapanmadan banka kapatılamaz.';
  end if;
  h := oyun.sm_tasfiye_hesap(s.id);
  if (h->>'ham')::numeric < 0 then
    raise exception 'Bu şirketin borcu, kasası ve satılabilir varlıklarından % ₺ fazla. Borç kapanmadan şirket kendi isteğiyle kapatılamaz; önce borcu öde ya da kasaya para koy.',
      oyun.tl(-(h->>'ham')::numeric);
  end if;
  begin
    select coalesce(sum(x.tutar), 0) into v_yat from oyun.sirket_hareket x
     where x.sirket_id = s.id and x.zaman > t - interval '48 hours' and x.tutar > 0
       and x.aciklama like 'Ortak % şirket kasasına kendi parasından %';
    if v_yat >= 100000 then
      perform oyun.masak_ekle('sirket_bosaltma', new.acan, null, null, v_yat,
        format('%s için tasfiye (kapatma) önergesi açıldı. Son 48 saatte ortaklar kasaya %s ₺ yatırmıştı; tasfiyede dağıtılacak tutar yaklaşık %s ₺.',
               s.ad, oyun.tl(v_yat), oyun.tl((h->>'havuz')::numeric)));
    end if;
  exception when others then raise warning 'sm_tasfiye_kapi masak: %', sqlerrm;
  end;
  return new;
end $$;
drop trigger if exists sm_tasfiye_kapi on oyun.genel_kurul;
create trigger sm_tasfiye_kapi before insert on oyun.genel_kurul
  for each row execute function oyun.sm_tasfiye_kapi();

-- Gönüllü kapanış kaydı: tasfiye, genel_kurul satırı hâlâ 'acik' iken şirketi pasif yapar (iflasta açık tasfiye önergesi olmaz).
create or replace function oyun.sm_kapanis_kaydet() returns trigger
language plpgsql security definer set search_path to '' as $$
begin
  begin
    if exists (select 1 from oyun.genel_kurul g where g.sirket_id = new.id and g.tur = 'tasfiye' and g.durum = 'acik') then
      insert into oyun.sm_kapanis (sirket_id, user_id, zaman)
      select new.id, o.user_id, oyun.simdi() from oyun.sirket_ortaklari o where o.sirket_id = new.id and o.pay >= 50;
    end if;
  exception when others then raise warning 'sm_kapanis_kaydet: %', sqlerrm;
  end;
  return new;
end $$;
drop trigger if exists sm_kapanis_kaydet on oyun.sirketler;
create trigger sm_kapanis_kaydet after update of aktif on oyun.sirketler
  for each row when (old.aktif and not new.aktif) execute function oyun.sm_kapanis_kaydet();

create or replace function oyun.sm_kurulus_isaret() returns trigger
language plpgsql security definer set search_path to '' as $$
begin
  begin
    if new.kurucu is not null and exists (select 1 from oyun.sm_kapanis k
         where k.user_id = new.kurucu and k.zaman > oyun.simdi() - interval '30 days') then
      insert into oyun.sm_koruma_yok (sirket_id, zaman) values (new.id, oyun.simdi()) on conflict do nothing;
    end if;
  exception when others then raise warning 'sm_kurulus_isaret: %', sqlerrm;
  end;
  return new;
end $$;
drop trigger if exists sm_kurulus_isaret on oyun.sirketler;
create trigger sm_kurulus_isaret after insert on oyun.sirketler
  for each row execute function oyun.sm_kurulus_isaret();

-- Kuruluş koruması istisnası (yerinde yama; metin bulunamazsa kurulum bilerek hata verir).
select oyun.fn_yama('oyun.pazar_tahmin_ic(bigint,smallint,smallint,text,timestamptz,numeric)'::regprocedure, '/*SM_KORUMA*/', array[
  'and zt < s.kurulus + make_interval(days => da.koruma_gun + 1) then',
  'and zt < s.kurulus + make_interval(days => da.koruma_gun + 1) /*SM_KORUMA*/ and not exists (select 1 from oyun.sm_koruma_yok ky where ky.sirket_id = s.id) then']);

-- ───────────────────────── 1) MASA ─────────────────────────
create or replace function public.sirket_masasi() returns jsonb
language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); r record; th jsonb;
  liste jsonb := '[]'::jsonb; v_net numeric; v_stok boolean; v_konk timestamptz; v_durum text; v_il text;
begin
  for r in select s.*, o.pay, o.kar_kasada from oyun.sirketler s
             join oyun.sirket_ortaklari o on o.sirket_id = s.id
            where o.user_id = p.id and o.pay > 0 and s.aktif
            order by o.pay desc, s.kurulus limit 30 loop
    th := oyun.sm_tahmin(r.id);
    v_net := (th->>'net')::numeric;
    v_konk := (select k.bit from oyun.sirket_konkordato k where k.sirket_id = r.id and k.durum = 'surec' limit 1);
    v_stok := (exists (select 1 from oyun.npc_stok n where n.sirket_id = r.id)
               and not exists (select 1 from oyun.npc_stok n where n.sirket_id = r.id and n.adet > 0))
           or (exists (select 1 from oyun.eko_isletmeler e where e.sirket_id = r.id and e.tur = 'magaza')
               and not exists (select 1 from oyun.eko_urun_stok u where u.sirket_id = r.id and u.adet > 0));
    v_durum := case when v_konk is not null then 'konkordato'
                    when v_stok then 'stok'
                    when v_net is null then 'belirsiz'
                    when v_net > r.sermaye * 0.002 then 'karda'
                    when v_net >= -r.sermaye * 0.005 then 'basabas'
                    else 'zararda' end;
    select i.ad into v_il from oyun.iller i
     where i.id = coalesce((select m.il_id from oyun.sirket_merkezleri m where m.sirket_id = r.id),
                           (select e.il_id from oyun.eko_isletmeler e where e.sirket_id = r.id limit 1),
                           (select ps.il_id from oyun.pazar_sirket ps where ps.sirket_id = r.id));
    liste := liste || jsonb_build_object(
      'id', r.id, 'ad', r.ad, 'sektor', r.sektor,
      'sektor_ad', coalesce((select k.ad from oyun.pazar_sektor k where k.kod = r.sektor),
                            case r.sektor when 'banka' then 'Banka' when 'ajans' then 'Ajans' else initcap(replace(r.sektor, '_', ' ')) end),
      'il', v_il, 'pay', r.pay, 'tek_ortak', r.pay = 100, 'halka_acik', coalesce(r.halka_acik, false),
      'yonetici', oyun.sirket_yonetici_mi(r.id, p.id),
      'kasa', oyun.kasa_goster('sirket', r.id, r.kasa), 'sermaye', r.sermaye, 'kurulus', r.kurulus,
      'durum', v_durum, 'konkordato_bitis', v_konk,
      'haftalik_net', v_net, 'gunluk_net', (th->>'gunluk_net')::numeric,
      'dagitilabilir', case when r.pay >= 50 and r.sektor <> 'banka' then oyun.dagitilabilir_kar(r.id) end,
      'kar_kasada', coalesce(r.kar_kasada, false),
      'kredi_borc', coalesce(oyun.yatirim_kredisi_borc(r.id), 0),
      'calisan', (select count(*) from oyun.istihdam ih where ih.sirket_id = r.id and ih.durum = 'aktif'),
      'subeler', coalesce((select jsonb_agg(jsonb_build_object('id', b.id, 'il', (select i2.ad from oyun.iller i2 where i2.id = b.il_id),
                    'acilis', b.acilis,
                    'net', (select (x->>'net')::numeric from jsonb_array_elements(coalesce(th->'subeler', '[]'::jsonb)) x where (x->>'id')::bigint = b.id limit 1))
                    order by b.acilis)
                  from oyun.sirket_il_subeleri b where b.sirket_id = r.id), '[]'::jsonb));
  end loop;
  return jsonb_build_object(
    'sirketler', liste,
    'hak', oyun.sirket_hakki(p.id),
    'dukkanlar', coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'tur', d.tur, 'ad', d.ad,
                    'il', (select i.ad from oyun.iller i where i.id = d.il_id), 'kasa', d.kasa) order by d.acilis)
                  from oyun.meslek_dukkan d where d.sahibi = p.id and d.aktif), '[]'::jsonb),
    'onergeler', coalesce((select jsonb_agg(jsonb_build_object('id', g.id, 'sirket_id', g.sirket_id,
                    'sirket', (select s2.ad from oyun.sirketler s2 where s2.id = g.sirket_id), 'baslik', g.baslik, 'bit', g.bit) order by g.bit)
                  from oyun.genel_kurul g join oyun.sirket_ortaklari o2 on o2.sirket_id = g.sirket_id and o2.user_id = p.id and o2.pay > 0
                 where g.durum = 'acik' and not exists (select 1 from oyun.genel_kurul_oy v where v.kurul_id = g.id and v.user_id = p.id)), '[]'::jsonb),
    'zaman', t);
end $$;

-- ───────────────────────── 2) KAPATMA ÖNİZLEMESİ ─────────────────────────
create or replace function public.sirket_kapat_onizle(p_sirket bigint) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); s oyun.sirketler; benim numeric; h jsonb; e jsonb := '[]'::jsonb;
  v_yol text; v_cari numeric; v_toplam_cari numeric; v_calisan int; v_sube int; v_proje int; v_onerge bigint; v_engel boolean := false; v_benim numeric;
begin
  select * into s from oyun.sirketler where id = p_sirket;
  if s.id is null or not s.aktif then raise exception 'Şirket bulunamadı ya da zaten kapalı.'; end if;
  select pay into benim from oyun.sirket_ortaklari where sirket_id = s.id and user_id = p.id;
  if coalesce(benim, 0) <= 0 and not oyun.sirket_yonetici_mi(s.id, p.id) then raise exception 'Bu şirketin ortağı değilsin.'; end if;
  benim := coalesce(benim, 0);
  h := oyun.sm_tasfiye_hesap(s.id);
  select id into v_onerge from oyun.genel_kurul where sirket_id = s.id and tur = 'tasfiye' and durum = 'acik' limit 1;
  v_yol := case when v_onerge is not null then 'acik_onerge'
                when benim >= 75 then 'hemen'
                when benim >= 5 or oyun.sirket_yonetici_mi(s.id, p.id) then 'oylama'
                else 'yok' end;
  select count(*) into v_calisan from oyun.istihdam where sirket_id = s.id and durum = 'aktif';
  select count(*) into v_sube from oyun.sirket_il_subeleri where sirket_id = s.id;
  select count(*) into v_proje from oyun.eko_projeler where sirket_id = s.id and kalan > 0;
  select coalesce(sum(borc), 0) into v_toplam_cari from oyun.ortak_cari where sirket_id = s.id;
  select coalesce(borc, 0) into v_cari from oyun.ortak_cari where sirket_id = s.id and user_id = p.id;
  v_cari := coalesce(v_cari, 0);

  if s.sektor = 'banka' and exists (select 1 from oyun.banka_mevduat m where m.banka_id = s.id and not m.kapandi) then
    v_engel := true;
    e := e || jsonb_build_object('tur', 'engel', 'kod', 'mevduat', 'metin', 'Bankada müşterilerin mevduatı duruyor. Mevduatlar ödenip kapanmadan banka kapatılamaz.');
  end if;
  if (h->>'ham')::numeric < 0 then
    v_engel := true;
    e := e || jsonb_build_object('tur', 'engel', 'kod', 'borc', 'tutar', -(h->>'ham')::numeric,
      'metin', format('Borç, kasa ve satılabilir varlıklardan %s ₺ fazla. Önce borcu öde ya da kasaya para koy.', oyun.tl(-(h->>'ham')::numeric)));
  end if;
  if v_yol = 'yok' then
    v_engel := true;
    e := e || jsonb_build_object('tur', 'engel', 'kod', 'pay', 'metin', 'Kapatma önergesi için en az %5 pay ya da şirket yöneticiliği gerekir.');
  end if;
  e := e || jsonb_build_object('tur', case when v_yol = 'hemen' then 'tamam' else 'bilgi' end, 'kod', 'yol', 'metin',
    case v_yol when 'hemen' then case when benim = 100 then 'Tek sahibi sensin: oylama gerekmez, hemen kapanır.' else format('Payın %%%s: oylama beklemeden hemen kapanır.', benim) end
               when 'oylama' then format('Payın %%%s: ortaklara 24 saatlik oylama açılır. Payların %%75''i "evet" derse şirket kapanır.', benim)
               when 'acik_onerge' then 'Bu şirket için açık bir kapatma oylaması zaten var.'
               else 'Kapatma önergesi veremezsin.' end);
  if (h->>'kredi')::numeric > 0 then
    e := e || jsonb_build_object('tur', 'bilgi', 'kod', 'kredi', 'metin', format('Kalan yatırım kredisi borcu (%s ₺) dağıtımdan önce düşülür.', oyun.tl((h->>'kredi')::numeric)));
  else
    e := e || jsonb_build_object('tur', 'tamam', 'kod', 'kredi', 'metin', 'Yatırım kredisi borcu yok.');
  end if;
  if v_sube > 0 then e := e || jsonb_build_object('tur', 'bilgi', 'kod', 'sube', 'metin', format('%s şube de kapanır: depozito tam, donanım yarı fiyatına paraya çevrilir.', v_sube)); end if;
  if v_calisan > 0 then e := e || jsonb_build_object('tur', 'bilgi', 'kod', 'calisan', 'metin', format('%s çalışanın sözleşmesi sona erer.', v_calisan)); end if;
  if v_proje > 0 then e := e || jsonb_build_object('tur', 'bilgi', 'kod', 'proje', 'metin', format('Yarım kalan %s proje, kalan kısmının %%90''ı üzerinden paraya çevrilir.', v_proje)); end if;
  if coalesce(s.halka_acik, false) then e := e || jsonb_build_object('tur', 'bilgi', 'kod', 'borsa', 'metin', 'Şirket halka açık: borsadaki açık satış emirleri iptal edilir, bütün pay sahipleri payı oranında ödeme alır.'); end if;
  if v_cari > 0 then e := e || jsonb_build_object('tur', 'bilgi', 'kod', 'cari', 'metin', format('Şirkete %s ₺ cari borcun var; payından düşülür.', oyun.tl(v_cari))); end if;
  e := e || jsonb_build_object('tur', 'bilgi', 'kod', 'koruma', 'metin', 'Şirket hakkın boşalır. 30 gün içinde kuracağın yeni şirkette 7 günlük kuruluş koruması uygulanmaz.');

  v_benim := case when v_toplam_cari = 0 then round((h->>'havuz')::numeric * benim / 100, 2)
                  else greatest(0, round(((h->>'havuz')::numeric + v_toplam_cari) * benim / 100 - v_cari, 2)) end;
  return jsonb_build_object('id', s.id, 'ad', s.ad, 'pay', benim, 'yol', v_yol, 'engel', v_engel, 'onerge', v_onerge,
    'kontrol', e, 'hesap', h, 'benim_tutar', v_benim, 'yaklasik', v_toplam_cari > 0);
end $$;

-- ───────────────────────── 3) TOPLU İŞLEM ─────────────────────────
-- p_onay = false: yalnız "ne olacak" listesi. p_onay = true: her şirket kendi içinde; birinin hatası diğerini durdurmaz.
create or replace function public.sirket_toplu(p_eylem text, p_sirketler bigint[], p_tutar numeric default null, p_onay boolean default false) returns jsonb
language plpgsql security definer set search_path to '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); r record; b record; satirlar jsonb := '[]'::jsonb;
  v_tutar numeric; v_j jsonb; v_toplam numeric := 0; v_n int := 0; v_sube_n int := 0; v_metin text; v_alt jsonb; th jsonb; v_net numeric; v_ok int;
begin
  if p_eylem is null or p_eylem not in ('kar', 'para', 'sube_zarar') then raise exception 'Geçersiz toplu işlem.'; end if;
  if p_sirketler is null or coalesce(array_length(p_sirketler, 1), 0) = 0 then raise exception 'En az bir şirket seç.'; end if;
  if array_length(p_sirketler, 1) > 30 then raise exception 'Bir seferde en çok 30 şirket seçilebilir.'; end if;
  if p_eylem = 'para' and (p_tutar is null or p_tutar <> round(p_tutar) or p_tutar < 1000 or p_tutar > 100000000) then
    raise exception 'Her şirkete konacak tutar 1.000 ₺ ile 100.000.000 ₺ arasında tam sayı olmalı.'; end if;
  if coalesce(p_onay, false) then
    if (select count(*) from oyun.sm_toplu_kayit k where k.user_id = p.id and k.zaman > t - interval '24 hours') >= 20 then
      raise exception 'Bugün için toplu işlem sınırına ulaştın (günde 20). Yarın yeniden deneyebilirsin.'; end if;
  end if;

  for r in select s.id, s.ad, s.sektor, s.sermaye, o.pay
             from oyun.sirketler s join oyun.sirket_ortaklari o on o.sirket_id = s.id and o.user_id = p.id and o.pay > 0
            where s.aktif and s.id = any (p_sirketler) order by s.ad loop
    if p_eylem = 'kar' then
      if r.sektor = 'banka' then
        satirlar := satirlar || jsonb_build_object('id', r.id, 'ad', r.ad, 'durum', 'atla', 'metin', 'Banka kârı banka yönetim ekranından dağıtılır.');
      elsif r.pay < 50 then
        satirlar := satirlar || jsonb_build_object('id', r.id, 'ad', r.ad, 'durum', 'atla', 'metin', 'Kâr payı dağıtmak için en az %50 pay gerekir.');
      else
        if coalesce(p_onay, false) then perform oyun.sirket_hesapla(r.id); end if;
        v_tutar := coalesce(oyun.dagitilabilir_kar(r.id), 0);
        if v_tutar < 1000 then
          satirlar := satirlar || jsonb_build_object('id', r.id, 'ad', r.ad, 'durum', 'atla', 'metin', 'Dağıtılabilir kâr yok (sermaye ve borçlar dağıtılamaz).');
        elsif not coalesce(p_onay, false) then
          satirlar := satirlar || jsonb_build_object('id', r.id, 'ad', r.ad, 'durum', 'yapilacak', 'tutar', floor(v_tutar * r.pay / 100),
            'metin', format('%s ₺ dağıtılır; payına %s ₺ düşer.', oyun.tl(v_tutar), oyun.tl(floor(v_tutar * r.pay / 100))));
          v_toplam := v_toplam + floor(v_tutar * r.pay / 100); v_n := v_n + 1;
        else
          begin
            v_j := public.sirket_kar_payi(r.id, v_tutar);
            satirlar := satirlar || jsonb_build_object('id', r.id, 'ad', r.ad, 'durum', 'tamam', 'tutar', floor(v_tutar * r.pay / 100),
              'metin', /*SM_DAGITILAN*/ format('%s ₺ dağıtıldı; payına %s ₺ düştü.', oyun.tl(coalesce((v_j->>'dagitilan')::numeric, v_tutar)), oyun.tl(floor(v_tutar * r.pay / 100))));
            v_toplam := v_toplam + floor(v_tutar * r.pay / 100); v_n := v_n + 1;
          exception when others then
            satirlar := satirlar || jsonb_build_object('id', r.id, 'ad', r.ad, 'durum', 'hata', 'metin', sqlerrm);
          end;
        end if;
      end if;

    elsif p_eylem = 'para' then
      if r.sermaye + p_tutar > 100000000 then
        satirlar := satirlar || jsonb_build_object('id', r.id, 'ad', r.ad, 'durum', 'atla', 'metin', 'Şirket 100 milyon ₺ sermaye sınırını aşar.');
      elsif not coalesce(p_onay, false) then
        satirlar := satirlar || jsonb_build_object('id', r.id, 'ad', r.ad, 'durum', 'yapilacak', 'tutar', p_tutar,
          'metin', format('Kasaya %s ₺ konur.', oyun.tl(p_tutar)));
        v_toplam := v_toplam + p_tutar; v_n := v_n + 1;
      else
        begin
          v_j := public.sirket_kasa_yatir(r.id, p_tutar);
          satirlar := satirlar || jsonb_build_object('id', r.id, 'ad', r.ad, 'durum', 'tamam', 'tutar', p_tutar,
            'metin', format('Kasaya %s ₺ kondu.', oyun.tl(p_tutar)));
          v_toplam := v_toplam + p_tutar; v_n := v_n + 1;
        exception when others then
          satirlar := satirlar || jsonb_build_object('id', r.id, 'ad', r.ad, 'durum', 'hata', 'metin', sqlerrm);
        end;
      end if;

    else -- sube_zarar: 21 günlük kuruluş dönemini bitirmiş ve tahmini katkısı eksi olan şubeler
      if not oyun.sirket_yonetici_mi(r.id, p.id) then
        satirlar := satirlar || jsonb_build_object('id', r.id, 'ad', r.ad, 'durum', 'atla', 'metin', 'Şube kapatmak için şirketin yöneticisi olmalısın.');
      else
        th := oyun.sm_tahmin(r.id); v_alt := '[]'::jsonb; v_ok := 0; v_tutar := 0;
        for b in select sb.id, sb.acilis, (select i.ad from oyun.iller i where i.id = sb.il_id) il
                   from oyun.sirket_il_subeleri sb where sb.sirket_id = r.id and sb.acilis < t - interval '21 days' order by sb.acilis loop
          v_net := (select (x->>'net')::numeric from jsonb_array_elements(coalesce(th->'subeler', '[]'::jsonb)) x where (x->>'id')::bigint = b.id limit 1);
          continue when v_net is null or v_net >= 0;
          exit when v_sube_n >= 40;
          v_sube_n := v_sube_n + 1;
          begin
            v_j := public.sirket_sube_kapat(r.id, b.id, coalesce(p_onay, false));
            v_alt := v_alt || jsonb_build_object('il', b.il, 'haftalik', v_net, 'net', (v_j->>'net')::numeric);
            v_tutar := v_tutar + coalesce((v_j->>'net')::numeric, 0); v_ok := v_ok + 1;
          exception when others then
            v_alt := v_alt || jsonb_build_object('il', b.il, 'haftalik', v_net, 'hata', sqlerrm);
          end;
        end loop;
        if jsonb_array_length(v_alt) = 0 then
          satirlar := satirlar || jsonb_build_object('id', r.id, 'ad', r.ad, 'durum', 'atla', 'metin', 'Zarar eden olgun şube yok.');
        else
          v_metin := (select string_agg(case when x ? 'hata' then format('%s: %s', x->>'il', x->>'hata')
                                             else format('%s (haftada %s ₺ zarar) → kasaya %s ₺', x->>'il', oyun.tl(-(x->>'haftalik')::numeric), oyun.tl((x->>'net')::numeric)) end, ' · ')
                        from jsonb_array_elements(v_alt) x);
          satirlar := satirlar || jsonb_build_object('id', r.id, 'ad', r.ad,
            'durum', case when v_ok = 0 then 'hata' when coalesce(p_onay, false) then 'tamam' else 'yapilacak' end,
            'tutar', v_tutar, 'adet', v_ok, 'metin', v_metin);
          v_toplam := v_toplam + v_tutar; v_n := v_n + v_ok;
        end if;
      end if;
    end if;
  end loop;

  if coalesce(p_onay, false) then
    insert into oyun.sm_toplu_kayit (user_id, eylem, zaman, sonuc)
    values (p.id, p_eylem, t, jsonb_build_object('toplam', v_toplam, 'adet', v_n, 'satirlar', satirlar));
    delete from oyun.sm_tahmin_onbellek where sirket_id = any (p_sirketler);
  end if;
  return jsonb_build_object('eylem', p_eylem, 'onay', coalesce(p_onay, false), 'satirlar', satirlar, 'toplam', v_toplam, 'adet', v_n);
end $$;

-- ───────────────────────── izinler ─────────────────────────
revoke all on function oyun.sm_tahmin(bigint), oyun.sm_tasfiye_hesap(bigint), oyun.sm_tasfiye_kapi(), oyun.sm_kapanis_kaydet(), oyun.sm_kurulus_isaret() from public, anon, authenticated;
revoke all on function public.sirket_masasi(), public.sirket_kapat_onizle(bigint), public.sirket_toplu(text, bigint[], numeric, boolean) from public, anon;
grant execute on function public.sirket_masasi(), public.sirket_kapat_onizle(bigint), public.sirket_toplu(text, bigint[], numeric, boolean) to authenticated;

-- Masa ve önizleme yalnız okur: oyuncunun hazır yanıtlarını geçersiz kılmasın.
do $k$ begin
  if to_regclass('oyun.kalkan2_okuma') is not null then
    insert into oyun.kalkan2_okuma (ad, kaynak) values ('sirket_masasi', 'elle'), ('sirket_kapat_onizle', 'elle') on conflict (ad) do nothing;
  end if;
end $k$;
