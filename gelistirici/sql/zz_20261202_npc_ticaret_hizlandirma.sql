-- =====================================================================
-- 2026.12.02-4 · ŞİRKET KÂRLILIĞI + NPC ALIMLARI (Ercan: "Şirket kârlılıklarını makul bir seviyeye getir,
-- NPC alımlarını da hızlandır" — oyuncu şikâyeti: fabrikalar satış yapmıyor, inşaat evleri/dükkânları satamıyor,
-- market günde 10-15 su satıyor, 400-500 bin bağlanan şirketin geliri çok düşük)
-- ÖLÇÜM (02.12, son 72 saat):
--   * Mağaza: 22 mağazanın çoğu Kazanç Dengesi'nin HAFTALIK CİRO tavanına dayanmış (örn. 112.418 / 112.529);
--     tavan ciro üzerinden olduğu ve KDV cironun tamamından alındığı için net ≈ sermayenin günde %0,24'ü.
--     Tavana dayanan mağaza saatte ~1 ürün satıyor. Şehir müşteri kotası boş (İstanbul 3.600'de 168).
--   * Fabrika: tek satış yolu oyuncu mağazaları (toptan); satılmayan stok bekliyor (NPC alıcı yok).
--   * İnşaat: biten 81 dairenin 62'si, 8 dükkânın 7'si satılmamış; NPC konut alıcısı hiç yok.
-- ÇÖZÜM (27.11'de kurulup kapalı bırakılan NPC Kanal Dengesi'nin mağaza + toptancı kısımları açılır;
--        kitap ve etkinlik kanalları DEĞİŞMEZ — onlara yeni tavan gelmez):
--   1) Mağaza: KDV yalnız katma değerden (satış − alış); haftalık tavan ciro değil kâr üzerinden
--      (kâr ≈ temel tavanın 1,15 katı; temel tavan ≈ sermayenin haftada %15'i). NPC talebi hızlanır: ürün talebi ×1,33, saatlik müşteri sınırı
--      market 18→24, fastfood 22→28, diğer 16→22, rakip cezası %10→%6, fiyat esnekliği 3→2.
--   2) Fabrika: Toptancı Hali açılır — 3 saat satılmayan stok maliyet +%15'ten alınır
--      (günlük kâr payı = haftalık temel tavanın %80'i / 7). Toptancı fonksiyonundaki gizli hata
--      ("adet" sütun/değişken çakışması — her fabrikada sessizce düşüyordu) düzeltilir.
--   3) İnşaat: NPC konut/dükkân alıcısı — biten yapıda (2 saat sonra) satılmamış bölümler, maliyet payının
--      %50 üstü referans fiyata göre talep görür; liste fiyatı referansın %25'inden fazla üstündeyse ya da
--      KDV düşüldükten sonra maliyeti karşılamıyorsa (zararına satış) alınmaz. Vergi oyuncu satışıyla birebir aynı (KDV + kurumlar, kâr kaydı 'emlak').
--      Günlük il kotası max(2, 3 × il talep endeksi). Kâr haftalık temel tavanla sınırlı (konut kanalı).
--   NPC'nin aldığı bölüm: sahibi boş + satildi dolu (bu kombinasyon daha önce hiç yok). Bölüm kullanan
--   ekranlar ve satın alma kontrolleri bu durumu "satıldı" sayacak şekilde güncellenir.
-- =====================================================================

alter table oyun.npc_kanal_ayar add column if not exists kanal_acik text[] not null default '{}';
alter table oyun.npc_kanal_ayar add column if not exists insaat_kat numeric not null default 1.0;
alter table oyun.npc_kanal_ayar add column if not exists konut_marj numeric not null default 1.30;

-- Metin yaması (işaret varsa atlar; çapa yoksa hata verir)
create or replace function oyun._npc_yama(p_fn regprocedure, p_isaret text, p_eski text, p_yeni text) returns void
language plpgsql set search_path = '' as $$
declare d text := pg_get_functiondef(p_fn);
begin
  if position(p_isaret in d) > 0 then return; end if;
  if position(p_eski in d) = 0 then raise exception 'npc yaması: % içinde çapa yok: %', p_fn, left(p_eski, 80); end if;
  execute replace(d, p_eski, p_yeni);
end $$;

-- 1) Mağaza kanalı
select oyun._npc_yama('oyun.nk_kdv_matrah(numeric,numeric)'::regprocedure, 'kanal_acik',
  'select n.aktif from oyun.npc_kanal_ayar n', 'select (n.aktif or ''magaza'' = any(n.kanal_acik)) from oyun.npc_kanal_ayar n');
select oyun._npc_yama('oyun.nk_perakende_birim(numeric,numeric)'::regprocedure, 'kanal_acik',
  'n.id is not null and n.aktif', 'n.id is not null and (n.aktif or ''magaza'' = any(n.kanal_acik))');
select oyun._npc_yama('oyun.nk_perakende_esd(numeric,numeric,numeric)'::regprocedure, 'kanal_acik',
  'n.id is not null and n.aktif', 'n.id is not null and (n.aktif or ''magaza'' = any(n.kanal_acik))');
select oyun._npc_yama('oyun.sd_perakende_tavan(bigint,timestamptz)'::regprocedure, 'kanal_acik',
  'n.id is not null and n.aktif', 'n.id is not null and (n.aktif or ''magaza'' = any(n.kanal_acik))');

-- Kanal kalan hakkı: kanal bazında açılır; konut (insaat) kanalı etkinlik gibi 7 günlük pencere
select oyun._npc_yama('oyun.nk_kalan(bigint,text,timestamptz)'::regprocedure, 'kanal_acik',
  'if n.id is null or not n.aktif then return null; end if;',
  'if n.id is null or not (n.aktif or p_kanal = any(n.kanal_acik)) then return null; end if;');
select oyun._npc_yama('oyun.nk_kalan(bigint,text,timestamptz)'::regprocedure, 'insaat_kat',
  'when ''toptanci'' then n.toptanci_kat else 0 end;',
  'when ''toptanci'' then n.toptanci_kat when ''insaat'' then n.insaat_kat else 0 end;');
select oyun._npc_yama('oyun.nk_kalan(bigint,text,timestamptz)'::regprocedure, 'in (''etkinlik'', ''insaat'')',
  'if p_kanal = ''etkinlik'' then return greatest(0, round(w - h)); end if;',
  'if p_kanal in (''etkinlik'', ''insaat'') then return greatest(0, round(w - h)); end if;');

-- 2) Toptancı Hali kanal bayrağıyla
select oyun._npc_yama('oyun.eko_toptanci_tick()'::regprocedure, 'kanal_acik',
  'if n.id is null or not n.aktif or not n.toptanci_acik then',
  'if n.id is null or not (n.aktif or ''toptanci'' = any(n.kanal_acik)) or not n.toptanci_acik then');

select oyun._npc_yama('oyun.eko_toptanci_tick()'::regprocedure, 'xs.adet - q',
  'update oyun.eko_urun_stok set adet = adet - q, guncelleme = t where sirket_id = f.id and urun = st.urun;',
  'update oyun.eko_urun_stok xs set adet = xs.adet - q, guncelleme = t where xs.sirket_id = f.id and xs.urun = st.urun;');

-- NPC mağaza talebini hızlandır
select oyun._npc_yama('oyun.eko_ticaret_tick()'::regprocedure, 'item.talep/6.0',
  'talep:=greatest(0,round((item.talep/8.0)*faktor)::integer);',
  'talep:=greatest(0,round((item.talep/6.0)*faktor)::integer);');
select oyun._npc_yama('oyun.eko_ticaret_tick()'::regprocedure, 'rakip-1)*.06',
  '/(1+greatest(0,rakip-1)*.1);', '/(1+greatest(0,rakip-1)*.06);');
select oyun._npc_yama('oyun.eko_ticaret_tick()'::regprocedure, 'when ''market'' then 24 when ''fastfood'' then 28 else 22 end',
  '(case mag.magaza_kategori when ''market'' then 18 when ''fastfood'' then 22 else 16 end)',
  '(case mag.magaza_kategori when ''market'' then 24 when ''fastfood'' then 28 else 22 end)');
update oyun.sirket_denge_ayar set fiyat_esneklik = 2 where fiyat_esneklik > 2;

-- 3) Bölüm kullanan fonksiyonlar: NPC'nin aldığı bölüm (sahibi boş + satildi dolu) satılmış sayılır
--    (yalnız eko_bolumler takma adları: b, bo, b2, bb — diğer 'sahibi' sütunlu tablolar bu fonksiyonlarda yok)
do $$
declare f regprocedure; d text; y text;
begin
  foreach f in array array['public.eko_emlak_islem(text,jsonb)', 'public.eko_emlak_panel(smallint)', 'oyun.genel_kurul_kapat(bigint,boolean)',
                           'public.ilan_meydani(jsonb)', 'public.sirket_insaat_portfoyu(bigint)']::regprocedure[] loop
    d := pg_get_functiondef(f);
    if position('/*npc_konut*/' in d) > 0 then continue; end if;
    -- kira (kira_bedeli) satırları oyuncu mülkiyetine aittir, onlara dokunulmaz
    select string_agg(case when l like '%kira_bedeli%' then l else
             regexp_replace(regexp_replace(l, '\m([a-z][a-z0-9_]*)\.sahibi is not null', '(\1.sahibi is not null or \1.satildi is not null)', 'g'),
                            '\m([a-z][a-z0-9_]*)\.sahibi is null', '(\1.sahibi is null and \1.satildi is null)', 'g') end, E'\n' order by i)
      into y from regexp_split_to_table(d, E'\n') with ordinality as x(l, i);
    if y = d then raise exception 'npc_konut: % içinde değişecek koşul yok', f; end if;
    y := regexp_replace(y, '\$function\$', '$function$/*npc_konut*/', '');
    execute y;
  end loop;
end $$;

-- NPC konut/dükkân alıcısı (maliyet ve vergi oyuncu satışındaki eko_yapi_satis_vergisi ile aynı)
create or replace function oyun.eko_konut_npc_tick() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare t timestamptz := oyun.simdi(); n oyun.npc_kanal_ayar := oyun.nk_a(); r record; o record;
  ref numeric; maliyet numeric; oran numeric; p_gun numeric; p numeric; kalan numeric; kar numeric; kdv numeric; kv numeric;
  hareket bigint; adet int := 0; ciro numeric := 0; gb timestamptz; te numeric; kota int; satilan int; acik text;
begin
  if n.id is null or not (n.aktif or 'insaat' = any(n.kanal_acik)) then return jsonb_build_object('kapali', true); end if;
  if not pg_try_advisory_xact_lock(424263) then return jsonb_build_object('kilitli', true); end if;
  gb := ((t at time zone 'Europe/Istanbul')::date)::timestamp at time zone 'Europe/Istanbul';
  for r in select b.id, b.tur, b.alan_m2, b.satis_fiyati, y.sirket_id, y.il_id, y.ad,
                  round((y.maliyet + coalesce(a.fiyat, 0)) / greatest(1, y.daire_sayisi + y.dukkan_sayisi), 2) as birim_maliyet
             from oyun.eko_bolumler b
             join oyun.eko_yapilar y on y.id = b.yapi_id
             join oyun.sirketler s on s.id = y.sirket_id and s.aktif
             left join oyun.eko_arsalar a on a.id = y.arsa_id
            where b.sahibi is null and b.satildi is null and b.satis_fiyati > 0 and y.bitis <= t - interval '2 hours'
            order by md5(b.id::text || to_char(t, 'YYYYMMDDHH24MI')) limit 300
  loop
    begin
      maliyet := r.birim_maliyet;
      if r.satis_fiyati - oyun.eko_vergi_hesap('satis', r.satis_fiyati) <= maliyet then continue; end if;  -- KDV sonrası zararına ilan: NPC almaz
      ref := round(greatest(maliyet, 1) * greatest(1, n.konut_marj));
      if r.satis_fiyati > ref * 1.25 then continue; end if;         -- fahiş fiyata NPC alıcı yok
      oran := ref / greatest(1, r.satis_fiyati);
      te := greatest(0.2, coalesce(oyun.il_talep_endeksi(r.il_id), 1));
      p_gun := least(0.9, greatest(0.25, 0.5 * power(te, 0.3)))
               * case when oran >= 1 then least(1.3, power(oran, 0.8)) else power(oran, 2.5) end
               * case when r.tur = 'dukkan' then 0.7 else 1 end;
      p := 1 - power(1 - least(0.95, p_gun), 1.0 / 48);              -- 30 dakikada bir
      if random() >= p then continue; end if;
      kota := greatest(2, round(3 * te)::int);
      select count(*) into satilan from oyun.eko_bolumler b2 join oyun.eko_yapilar y2 on y2.id = b2.yapi_id
       where y2.il_id = r.il_id and b2.sahibi is null and b2.satildi >= gb;
      if satilan >= kota then continue; end if;
      kdv := oyun.eko_vergi_hesap('satis', r.satis_fiyati);
      kar := r.satis_fiyati - maliyet - kdv;
      kv := oyun.eko_vergi_hesap('kar', greatest(0, kar));
      kalan := oyun.nk_kalan(r.sirket_id, 'insaat', t);
      if kalan is not null and kalan <= 0 then perform oyun.nk_tavan_bildir(r.sirket_id, 'insaat', t); continue; end if;
      update oyun.eko_bolumler set satildi = t where id = r.id and sahibi is null and satildi is null;
      if not found then continue; end if;
      update oyun.sirketler set kasa = kasa + r.satis_fiyati - kdv - kv, son_islem = t where id = r.sirket_id;
      acik := format('%s · %s satıldı (%s m², NPC alıcı, %s ₺)', r.ad, case r.tur when 'daire' then 'daire' else 'dükkân' end,
                     r.alan_m2, oyun.tl(r.satis_fiyati));
      insert into oyun.eko_islem_kayit(sirket_id, diger_sirket, oyuncu, tur, tutar, aciklama)
      values (r.sirket_id, null, null, 'konut_npc', r.satis_fiyati, acik) returning id into hareket;
      if oyun.eko_vergi_tahsil(r.sirket_id, 'satis', r.satis_fiyati, 'yapi_satis', r.id) <> kdv
         or oyun.eko_vergi_tahsil(r.sirket_id, 'kar', greatest(0, kar), 'yapi_kurumlar', r.id) <> kv then
        raise exception 'Konut satışı vergisi uyuşmuyor.';
      end if;
      perform oyun.eko_kar_yaz(r.sirket_id, 'emlak', r.id, r.satis_fiyati, kdv + kv, kar - kv, t);
      perform oyun.nk_yaz(r.sirket_id, 'insaat', greatest(0, kar), r.satis_fiyati, 0, t);
      for o in select distinct user_id from oyun.sirket_ortaklari where sirket_id = r.sirket_id loop
        perform oyun.bildir(o.user_id, acik || '. Bedel (vergiler düşülerek) şirket kasasına geçti.', t);
      end loop;
      adet := adet + 1; ciro := ciro + r.satis_fiyati;
    exception when others then
      perform oyun.tick_hata_yaz('eko_konut_npc', sqlerrm, 'bolum ' || r.id);
    end;
  end loop;
  return jsonb_build_object('adet', adet, 'ciro', ciro);
end $$;
revoke all on function oyun.eko_konut_npc_tick(), oyun._npc_yama(regprocedure, text, text, text) from public, anon, authenticated;

insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif)
values ('eko_konut_npc', 'select oyun.eko_konut_npc_tick()', 30, 3, 150, true)
on conflict (adim) do update set komut = excluded.komut, periyot_dk = excluded.periyot_dk, aktif = true;

-- Ayarlar: yalnız mağaza, toptancı ve konut kanalları açık (kitap/etkinlik aynen kalır)
update oyun.npc_kanal_ayar set kanal_acik = array['magaza', 'toptanci', 'insaat'], toptanci_marj = 15, toptanci_kat = 0.8, konut_marj = 1.50,
  toptanci_bekleme_saat = 3, guncelleme = now() where id = 1;
