-- 16.12.2026 — AFET VE SİGORTA MERKEZİ (sunucu + uygulama)
-- Ercan: "Afet ve sigortayı getir." (Atıl duran iki sistem canlandırılıyor.)
--
-- TESPİT EDİLEN HATA: oyun.sigorta_afet_gunluk_isle() 25 Ekim'den beri HER GÜN çöküyordu.
--   Sebep: fonksiyonun içinde "m" adında bir record değişkeni var; şehir döngüsünün alt sorgusunda da
--   "oyun.yatirim_mulkleri m" takma adı kullanılmış. PL/pgSQL "m.il_id" ifadesini tablo yerine atanmamış
--   değişkene bağladığı için her çalıştırmada "record \"m\" is not assigned yet" hatası veriyordu.
--   Sonuç: oyunda bugüne kadar HİÇ şehir afeti olmadı (sigorta_afet_gunleri tablosu boş).
-- İKİNCİ TESPİT: işletme risk motoru (sigorta_gunluk_risk_isle) çalışıyordu; 30 Kasım'dan bu yana
--   36 hasar / 3,2 milyon ₺ zarar yazdı ama tek kuruş tazminat ödenmedi ve oyuncuya hiç bildirim gitmedi.
--   Oyuncu hasarı yalnız şirket hareketlerinde görebiliyordu, poliçe alması gerektiğini bilmiyordu.
--
-- BU DOSYA NE GETİRİYOR
--  1) Afet ilanı (oyun.afet_ilan_tick) — her akşam 20.00 (TR) çekiliş: 30 günde en çok 3 afet, aynı il
--     45 gün içinde iki kez vurulmaz, günlük ihtimal %12, şiddet 1–5. Afet önce İLAN edilir, hasar 6 saat sonra işlenir.
--  2) Makam müdahalesi (public.afet_mudahale_uygula) — belediye başkanı belediye kasasından, vali/İçişleri
--     valilik ödeneği veya bakanlık kasasından karar alır. Her makam bir kez; toplam hasar azaltma tavanı %45.
--     Müdahale edilmezse il memnuniyeti -4 düşer, tam müdahalede -1.
--  3) Hasar işleme (oyun.afet_hasar_tick) — 5 dakikada bir, süresi dolan afetin hasarını yazar, poliçesi olana
--     muafiyet/teminat sınırında tazminat ödetir, HER etkilenen işletme sahibine bildirim gönderir, Gündem'e haber düşer.
--  4) Afet bağışı (public.afet_bagis_yap) — oyuncular cüzdanından afet fonuna bağış yapar; fon hasardan 24 saat
--     sonra zarar oranına göre etkilenen işletmelere dağıtılır. Bağışçılar panelde herkese görünür.
--  5) İşletme poliçesi 2.0 (public.sigorta_isletme_police_al2) — teminat tavanı 500 bin ₺'den 5 milyon ₺'ye çıktı
--     (oyuncu serveti büyüdü), 3 gün / 7 gün seçeneği geldi. Eski RPC silinmedi; mağazadaki eski uygulama çalışmaya devam eder.
--  6) public.afet_merkezi_panel — Afet ve Sigorta Merkezi ekranının verisi.
-- Yayın ölçeği: tüm tick'ler kilitli, limitli, tekrar çalıştırılabilir; hasar döngüsü afet başına tek seferde en çok 400 şirket.
-- Oyuncu verisi silinmez; yalnız sütun/tablo/işlev eklenir.

-- ───────────────────────── 1) Afet kaydı genişletme ─────────────────────────
alter table oyun.sigorta_sehir_afetleri add column if not exists kademe smallint not null default 2;
alter table oyun.sigorta_sehir_afetleri add column if not exists durum text not null default 'kapandi';
alter table oyun.sigorta_sehir_afetleri add column if not exists mudahale_son timestamptz;
alter table oyun.sigorta_sehir_afetleri add column if not exists hasar_zamani timestamptz;
alter table oyun.sigorta_sehir_afetleri add column if not exists azaltma numeric not null default 0;
alter table oyun.sigorta_sehir_afetleri add column if not exists toplam_zarar numeric not null default 0;
alter table oyun.sigorta_sehir_afetleri add column if not exists toplam_tazminat numeric not null default 0;
alter table oyun.sigorta_sehir_afetleri add column if not exists bagis_fon numeric not null default 0;
alter table oyun.sigorta_sehir_afetleri add column if not exists bagis_dagitildi boolean not null default false;
create index if not exists sigorta_sehir_afet_durum_idx on oyun.sigorta_sehir_afetleri(durum, hasar_zamani);
create index if not exists sigorta_sehir_afet_il_idx on oyun.sigorta_sehir_afetleri(il_id, olusturma desc);

alter table oyun.sigorta_isletme_hasarlari add column if not exists afet_id bigint;
create index if not exists sigorta_isletme_hasar_afet_idx on oyun.sigorta_isletme_hasarlari(afet_id);
create index if not exists sigorta_isletme_hasar_isletme_idx on oyun.sigorta_isletme_hasarlari(isletme, id desc);

-- ───────────────────────── 2) Müdahale kataloğu ve kayıtları ─────────────────────────
create table if not exists oyun.afet_mudahale_katalog (
  kod text primary key,
  makam text not null,                  -- 'bel' | 'vali'
  ad text not null,
  aciklama text not null,
  gun_kat numeric not null,             -- maliyet = gun_kat × ilin günlük geliri (milyar ₺)
  azaltma numeric not null,             -- hasarı azaltma oranı
  mem numeric not null default 0,       -- il memnuniyetine etkisi
  sira smallint not null default 1,
  aktif boolean not null default true);

insert into oyun.afet_mudahale_katalog(kod,makam,ad,aciklama,gun_kat,azaltma,mem,sira) values
 ('bel_ekip','bel','Belediye ekipleri ve iş makinesi sevki',
  'İtfaiye, fen işleri ve iş makineleri bölgeye sevk edilir. Hızlı ama sınırlı etki.',0.6,0.12,1.5,1),
 ('bel_barinma','bel','Geçici barınma ve yardım dağıtımı',
  'Çadır/konteyner alanı kurulur, yemek ve yardım dağıtılır. Maliyeti yüksek, halk üzerindeki etkisi büyük.',1.2,0.20,3.0,2),
 ('afad_ekip','vali','AFAD arama kurtarma seferberliği',
  'Valilik koordinasyonunda AFAD ekipleri görevlendirilir.',0.8,0.18,1.5,1),
 ('afad_genis','vali','Geniş çaplı müdahale ve acil ödenek',
  'Komşu illerden ekip takviyesi, acil yardım ödeneği ve iş makinesi desteği.',1.6,0.28,3.0,2)
on conflict (kod) do update set makam=excluded.makam, ad=excluded.ad, aciklama=excluded.aciklama,
  gun_kat=excluded.gun_kat, azaltma=excluded.azaltma, mem=excluded.mem, sira=excluded.sira, aktif=true;

create table if not exists oyun.afet_mudahale (
  id bigserial primary key,
  afet_id bigint not null references oyun.sigorta_sehir_afetleri(id) on delete cascade,
  makam text not null,
  user_id uuid,
  secim text not null,
  maliyet numeric not null default 0,
  azaltma numeric not null default 0,
  kaynak text,
  zaman timestamptz not null default now());
create unique index if not exists afet_mudahale_tek_idx on oyun.afet_mudahale(afet_id, makam);

create table if not exists oyun.afet_bagis (
  id bigserial primary key,
  afet_id bigint not null references oyun.sigorta_sehir_afetleri(id) on delete cascade,
  user_id uuid not null,
  tutar numeric not null,
  zaman timestamptz not null default now());
create index if not exists afet_bagis_afet_idx on oyun.afet_bagis(afet_id, tutar desc);

-- ───────────────────────── 3) Afet ilanı ─────────────────────────
create or replace function oyun.afet_ilan_tick()
returns jsonb language plpgsql security definer set search_path to '' as $$
declare
  t timestamptz := oyun.simdi();
  v_il smallint; v_kademe smallint; v_olay text; v_id bigint; v_ad text; v_s numeric; v_vali uuid; r record;
begin
  if not pg_try_advisory_xact_lock(20261216, 1) then return jsonb_build_object('durum','kilitli'); end if;
  -- Kalıcı kota: 30 günde en çok 3 afet.
  if (select count(*) from oyun.sigorta_sehir_afetleri a where a.olusturma > t - interval '30 days') >= 3 then
    return jsonb_build_object('durum','aylik_kota_dolu');
  end if;
  -- Açık afet varken yenisi ilan edilmez.
  if exists (select 1 from oyun.sigorta_sehir_afetleri a where a.durum = 'mudahale') then
    return jsonb_build_object('durum','acik_afet_var');
  end if;
  if random() >= 0.12 then return jsonb_build_object('durum','cekilis_bos'); end if;
  select i.id into v_il from oyun.iller i
   where (select count(*) from oyun.eko_isletmeler x join oyun.sirketler s on s.id = x.sirket_id
            where x.il_id = i.id and s.aktif) >= 3
     and not exists (select 1 from oyun.sigorta_sehir_afetleri a
                      where a.il_id = i.id and a.olusturma > t - interval '45 days')
   order by random() limit 1;
  if v_il is null then return jsonb_build_object('durum','uygun_il_yok'); end if;
  v_s := random();
  v_kademe := case when v_s < 0.30 then 1 when v_s < 0.60 then 2 when v_s < 0.82 then 3
                   when v_s < 0.95 then 4 else 5 end;
  v_olay := case when v_kademe >= 4 then (array['Deprem','Sel felaketi'])[1 + floor(random()*2)::int]
                 else (array['Fırtına','Orman yangını','Su baskını','Şiddetli dolu'])[1 + floor(random()*4)::int] end;
  select ad into v_ad from oyun.iller where id = v_il;
  insert into oyun.sigorta_sehir_afetleri(gun, il_id, olay, siddet, kademe, durum, mudahale_son, hasar_zamani)
  values ((t at time zone 'Europe/Istanbul')::date, v_il, v_olay,
          round((0.6 + v_kademe * 0.28)::numeric, 3), v_kademe, 'mudahale',
          t + interval '6 hours', t + interval '6 hours')
  returning id into v_id;
  perform oyun.olay('afet',
    format('%s''da %s. Şiddet: %s/5. Valilik ve belediyenin 6 saat içinde müdahale kararı vermesi bekleniyor.',
           v_ad, lower(v_olay), v_kademe), v_il, null, t);
  perform oyun.bm_il_bildir(v_il,
    format('%s: %s (şiddet %s/5). İlindeki işletmeler 6 saat sonra hasar görebilir. Afet ve Sigorta Merkezi''nden durumu izleyebilirsin.',
           v_ad, v_olay, v_kademe), t, null);
  for r in select m.user_id from oyun.makamlar m
            where m.tur = 'bel' and m.il_id = v_il and m.bit is null loop
    perform oyun.bildir(r.user_id,
      format('AFET: %s''da %s (şiddet %s/5). Belediye başkanı olarak 6 saatin var — Afet Merkezi''nden müdahale kararını ver, yoksa hasar tam uygulanır ve halkın memnuniyeti düşer.',
             v_ad, lower(v_olay), v_kademe), t);
  end loop;
  v_vali := (oyun.il_valisi(v_il)).hedef;
  if v_vali is not null then
    perform oyun.bildir(v_vali,
      format('AFET: %s''da %s (şiddet %s/5). Vali olarak 6 saat içinde AFAD müdahale kararını verebilirsin.',
             v_ad, lower(v_olay), v_kademe), t);
  end if;
  for r in select m.user_id from oyun.makamlar m
            where m.tur = 'bakan' and m.bakanlik = 'icisleri' and m.bit is null loop
    perform oyun.bildir(r.user_id,
      format('AFET: %s''da %s (şiddet %s/5). İçişleri Bakanı olarak bakanlık kasasından müdahale kararı verebilirsin.',
             v_ad, lower(v_olay), v_kademe), t);
  end loop;
  return jsonb_build_object('durum','ilan','afet', v_id, 'il', v_ad, 'kademe', v_kademe, 'olay', v_olay);
end $$;

-- ───────────────────────── 4) Hasar işleme ve bağış dağıtımı ─────────────────────────
create or replace function oyun.afet_hasar_tick()
returns jsonb language plpgsql security definer set search_path to '' as $$
declare
  t timestamptz := oyun.simdi();
  a record; r record; sir oyun.sirketler; pol oyun.sigorta_isletme_policeleri;
  v_zarar numeric; v_tazminat numeric; v_odenebilir numeric; v_kasa numeric; v_id bigint;
  v_ad text; v_sayi integer; v_top numeric; v_taz numeric; v_mem numeric; v_yonetici uuid;
  v_afet integer := 0; v_dagitim integer := 0; v_pay numeric;
begin
  if not pg_try_advisory_xact_lock(20261216, 2) then return jsonb_build_object('durum','kilitli'); end if;
  for a in select * from oyun.sigorta_sehir_afetleri
            where durum = 'mudahale' and hasar_zamani <= t order by id limit 3 loop
    select ad into v_ad from oyun.iller where id = a.il_id;
    v_sayi := 0; v_top := 0; v_taz := 0;
    for r in select distinct s.id from oyun.sirketler s
              join oyun.eko_isletmeler x on x.sirket_id = s.id
              where x.il_id = a.il_id and s.aktif and s.sektor <> 'banka'
                and s.sermaye >= 100000 and s.kasa > 0
              order by s.id limit 400 loop
      if random() >= (0.10 + a.kademe * 0.06) then continue; end if;
      -- Aynı gün zaten hasar kaydı varsa (günlük risk motoru ya da önceki afet) ikinci kez vurulmaz:
      -- sigorta_isletme_hasarlari(isletme, gun) tekil; yoksa tick çöker.
      if exists (select 1 from oyun.sigorta_isletme_hasarlari h
                  where h.isletme = r.id and h.gun = (t at time zone 'Europe/Istanbul')::date) then continue; end if;
      select * into sir from oyun.sirketler where id = r.id for update;
      if sir.id is null or not sir.aktif or sir.kasa <= 0 then continue; end if;
      v_zarar := round(sir.sermaye * (0.02 + random() * 0.03) * a.siddet * (1 - a.azaltma));
      v_zarar := least(greatest(0, sir.kasa), v_zarar);
      if v_zarar <= 0 then continue; end if;
      select * into pol from oyun.sigorta_isletme_policeleri p
       where p.isletme = sir.id and p.bas <= t and p.bit > t order by p.id desc limit 1;
      v_tazminat := case when pol.id is null then 0
        else least(pol.teminat, greatest(0, v_zarar - greatest(1000, round(v_zarar * pol.muafiyet_oran / 100)))) end;
      update oyun.sirketler set kasa = kasa - v_zarar where id = sir.id;
      v_odenebilir := 0;
      if pol.id is not null and v_tazminat > 0 then
        select greatest(0, kasa) into v_kasa from oyun.sirketler where id = pol.sigortaci for update;
        v_odenebilir := least(coalesce(v_kasa, 0), v_tazminat);
        if v_odenebilir > 0 then
          update oyun.sirketler set kasa = kasa - v_odenebilir where id = pol.sigortaci;
          update oyun.sirketler set kasa = kasa + v_odenebilir where id = sir.id;
        end if;
      end if;
      insert into oyun.sigorta_isletme_hasarlari(isletme, gun, olay, zarar, police_id, tazminat, odenen, afet_id)
      values (sir.id, (t at time zone 'Europe/Istanbul')::date,
              a.olay || ' (' || v_ad || ')', v_zarar, pol.id, v_tazminat, v_odenebilir, a.id)
      returning id into v_id;
      insert into oyun.eko_islem_kayit(sirket_id, tur, tutar, aciklama)
      values (sir.id, 'sigorta_hasar', -v_zarar, a.olay || ' (' || v_ad || ') afet zararı #' || v_id);
      if v_odenebilir > 0 then
        insert into oyun.eko_islem_kayit(sirket_id, diger_sirket, tur, tutar, aciklama)
        values (sir.id, pol.sigortaci, 'sigorta_tazminat', v_odenebilir, 'Afet tazminatı #' || v_id);
      end if;
      v_yonetici := coalesce(sir.yonetici, sir.kurucu);
      if v_yonetici is not null then
        perform oyun.bildir(v_yonetici,
          case when pol.id is null then
            format('%s · %s: "%s" şirketin %s ₺ hasar aldı. Poliçen olmadığı için zararı şirket karşıladı. İş Dünyası › Sigorta''dan poliçe alabilirsin.',
                   v_ad, a.olay, sir.ad, oyun.tl(v_zarar))
          else
            format('%s · %s: "%s" şirketin %s ₺ hasar aldı, sigortadan %s ₺ tazminat ödendi.',
                   v_ad, a.olay, sir.ad, oyun.tl(v_zarar), oyun.tl(v_odenebilir)) end, t);
      end if;
      if pol.id is not null and v_odenebilir > 0 then
        select coalesce(yonetici, kurucu) into v_yonetici from oyun.sirketler where id = pol.sigortaci;
        if v_yonetici is not null then
          perform oyun.bildir(v_yonetici,
            format('Sigorta: %s afetinde poliçeli işletmeye %s ₺ tazminat ödendi (hasar dosyası #%s).',
                   v_ad, oyun.tl(v_odenebilir), v_id), t);
        end if;
      end if;
      v_sayi := v_sayi + 1; v_top := v_top + v_zarar; v_taz := v_taz + v_odenebilir;
    end loop;
    v_mem := case when a.azaltma >= 0.30 then -1 when a.azaltma > 0 then -2 else -4 end;
    update oyun.il_durum set memnuniyet = oyun.sinir(memnuniyet + v_mem, 0, 100) where il_id = a.il_id;
    update oyun.sigorta_sehir_afetleri
       set durum = 'hasar', etkilenen = v_sayi, toplam_zarar = v_top, toplam_tazminat = v_taz
     where id = a.id;
    perform oyun.olay('afet',
      format('%s''daki %s bilançosu: %s işletme hasar gördü, toplam %s ₺ zarar, %s ₺ sigorta tazminatı ödendi.%s',
             v_ad, lower(a.olay), v_sayi, oyun.tl(v_top), oyun.tl(v_taz),
             case when a.azaltma >= 0.30 then ' Hızlı müdahale hasarı belirgin şekilde azalttı.'
                  when a.azaltma > 0 then ' Kısmi müdahale hasarı bir miktar azalttı.'
                  else ' Hiçbir makam müdahale kararı vermedi; hasar tam uygulandı.' end),
      a.il_id, null, t);
    perform oyun.bm_il_bildir(a.il_id,
      format('%s: %s sona erdi. %s işletme hasar gördü. Afet Merkezi''nden bağış yapabilirsin.',
             v_ad, lower(a.olay), v_sayi), t, null);
    v_afet := v_afet + 1;
  end loop;
  -- Bağış fonu: hasardan 24 saat sonra zarar oranına göre dağıtılır.
  for a in select * from oyun.sigorta_sehir_afetleri
            where durum = 'hasar' and not bagis_dagitildi and hasar_zamani <= t - interval '24 hours'
            order by id limit 3 loop
    select ad into v_ad from oyun.iller where id = a.il_id;
    if a.bagis_fon > 0 and a.toplam_zarar > 0 then
      for r in select h.isletme, h.zarar from oyun.sigorta_isletme_hasarlari h where h.afet_id = a.id loop
        v_pay := round(a.bagis_fon * (r.zarar / a.toplam_zarar));
        if v_pay <= 0 then continue; end if;
        update oyun.sirketler set kasa = kasa + v_pay where id = r.isletme;
        insert into oyun.eko_islem_kayit(sirket_id, tur, tutar, aciklama)
        values (r.isletme, 'afet_yardim', v_pay, v_ad || ' afet yardım fonundan pay');
        select coalesce(yonetici, kurucu) into v_yonetici from oyun.sirketler where id = r.isletme;
        if v_yonetici is not null then
          perform oyun.bildir(v_yonetici,
            format('%s afet yardım fonundan şirketine %s ₺ aktarıldı.', v_ad, oyun.tl(v_pay)), t);
        end if;
      end loop;
      perform oyun.olay('afet',
        format('%s afet yardım fonunda toplanan %s ₺ hasar gören işletmelere dağıtıldı.',
               v_ad, oyun.tl(a.bagis_fon)), a.il_id, null, t);
    end if;
    update oyun.sigorta_sehir_afetleri set bagis_dagitildi = true, durum = 'kapandi' where id = a.id;
    v_dagitim := v_dagitim + 1;
  end loop;
  return jsonb_build_object('durum','tamam','islenen_afet', v_afet, 'dagitim', v_dagitim);
end $$;

-- ───────────────────────── 5) Eski günlük afet işlevi: çökmeyi durdur ─────────────────────────
-- Şehir afetleri artık afet_ilan_tick/afet_hasar_tick ile yürüyor. Bu işlev yalnız mülk hasarlarının
-- bekleyen tazminat ödemelerini yapar (takma ad çakışması giderildi; artık hata vermez).
create or replace function oyun.sigorta_afet_gunluk_isle()
returns jsonb language plpgsql security definer set search_path to '' as $$
declare
  v_gun date := (now() at time zone 'Europe/Istanbul')::date;
  h record; v_kasa numeric; v_odenebilir numeric; v_sayi integer := 0;
begin
  perform pg_advisory_xact_lock(20261022, 99077);
  insert into oyun.sigorta_afet_gunleri(gun) values (v_gun) on conflict do nothing;
  if not found then return jsonb_build_object('durum','zaten_islendi','gun', v_gun); end if;
  for h in select hh.id, hh.sahip, hh.tazminat, hh.odenen, pp.sigortaci
            from oyun.sigorta_mulk_hasarlari hh
            join oyun.sigorta_mulk_policeleri pp on pp.id = hh.police_id
            where hh.odenen < hh.tazminat order by hh.id loop
    select greatest(0, kasa) into v_kasa from oyun.sirketler where id = h.sigortaci for update;
    v_odenebilir := least(coalesce(v_kasa, 0), h.tazminat - h.odenen);
    if v_odenebilir > 0 then
      update oyun.sirketler set kasa = kasa - v_odenebilir where id = h.sigortaci;
      perform oyun.para_islem(h.sahip, v_odenebilir, 'sigorta_tazminat',
                              'Bekleyen mülk hasarı ödemesi #' || h.id, now());
      update oyun.sigorta_mulk_hasarlari set odenen = odenen + v_odenebilir where id = h.id;
      v_sayi := v_sayi + 1;
    end if;
  end loop;
  return jsonb_build_object('durum','tamam','gun', v_gun, 'odeme', v_sayi);
end $$;

-- ───────────────────────── 6) İşletme risk motoruna bildirim ─────────────────────────
create or replace function oyun.sigorta_gunluk_risk_isle()
returns jsonb language plpgsql security definer set search_path to '' as $$
declare
  v_gun date := (now() at time zone 'Europe/Istanbul')::date;
  r record; pol oyun.sigorta_isletme_policeleri; v_zarar numeric; v_tazminat numeric;
  v_odenebilir numeric; v_id bigint; v_kasa numeric; v_olay text; v_sayi integer := 0;
  h record; v_yonetici uuid; v_ad text;
begin
  if not exists (select 1 from oyun.eko_isletmeler i join oyun.sirketler s on s.id = i.sirket_id
                  where i.tur = 'sigorta' and s.aktif) then
    return jsonb_build_object('durum','sigortaci_bekleniyor','tarih', v_gun);
  end if;
  insert into oyun.sigorta_isletme_risk_gunleri(gun) values (v_gun) on conflict do nothing;
  if not found then return jsonb_build_object('durum','zaten_islendi','tarih', v_gun); end if;
  -- Önce bekleyen tazminatlar: sigortacının kasası dolunca ödenir.
  for h in select hh.id, hh.isletme, hh.tazminat, hh.odenen, pp.sigortaci
            from oyun.sigorta_isletme_hasarlari hh
            join oyun.sigorta_isletme_policeleri pp on pp.id = hh.police_id
            where hh.odenen < hh.tazminat order by hh.id loop
    select greatest(0, kasa) into v_kasa from oyun.sirketler where id = h.sigortaci for update;
    v_odenebilir := least(greatest(0, coalesce(v_kasa, 0)), h.tazminat - h.odenen);
    if v_odenebilir > 0 then
      update oyun.sirketler set kasa = kasa - v_odenebilir where id = h.sigortaci;
      update oyun.sirketler set kasa = kasa + v_odenebilir where id = h.isletme;
      update oyun.sigorta_isletme_hasarlari set odenen = odenen + v_odenebilir where id = h.id;
      select coalesce(yonetici, kurucu), ad into v_yonetici, v_ad from oyun.sirketler where id = h.isletme;
      if v_yonetici is not null then
        perform oyun.bildir(v_yonetici,
          format('Sigorta: "%s" şirketinin bekleyen hasar dosyası için %s ₺ tazminat ödendi.',
                 v_ad, oyun.tl(v_odenebilir)), now());
      end if;
    end if;
  end loop;
  for r in select s.id, s.sermaye, s.kasa, s.ad, coalesce(s.yonetici, s.kurucu) as yon
            from oyun.sirketler s
            where s.aktif and s.sektor <> 'banka' and s.sermaye >= 100000 and s.kasa > 0 order by s.id loop
    if random() >= 0.006 then continue; end if;
    if exists (select 1 from oyun.sigorta_isletme_hasarlari hh
                where hh.isletme = r.id and hh.gun = v_gun) then continue; end if;
    v_olay := (array['Yangın hasarı','Su baskını','Hırsızlık / vandalizm','Ekipman arızası'])[1 + floor(random()*4)::int];
    v_zarar := least(r.kasa, round(r.sermaye * (0.06 + random() * 0.16)));
    if v_zarar <= 0 then continue; end if;
    select * into pol from oyun.sigorta_isletme_policeleri p
     where p.isletme = r.id and p.bas <= now() and p.bit > now() order by p.id desc limit 1;
    v_tazminat := case when pol.id is null then 0
      else least(pol.teminat, greatest(0, v_zarar - greatest(1000, round(v_zarar * pol.muafiyet_oran / 100)))) end;
    update oyun.sirketler set kasa = kasa - v_zarar where id = r.id;
    v_odenebilir := 0;
    if pol.id is not null and v_tazminat > 0 then
      select greatest(0, kasa) into v_kasa from oyun.sirketler where id = pol.sigortaci for update;
      v_odenebilir := least(greatest(0, coalesce(v_kasa, 0)), v_tazminat);
      if v_odenebilir > 0 then
        update oyun.sirketler set kasa = kasa - v_odenebilir where id = pol.sigortaci;
        update oyun.sirketler set kasa = kasa + v_odenebilir where id = r.id;
      end if;
    end if;
    insert into oyun.sigorta_isletme_hasarlari(isletme, gun, olay, zarar, police_id, tazminat, odenen)
    values (r.id, v_gun, v_olay, v_zarar, pol.id, v_tazminat, v_odenebilir) returning id into v_id;
    insert into oyun.eko_islem_kayit(sirket_id, tur, tutar, aciklama)
    values (r.id, 'sigorta_hasar', -v_zarar, v_olay || ': oyun içi işletme hasarı #' || v_id);
    if v_odenebilir > 0 then
      insert into oyun.eko_islem_kayit(sirket_id, diger_sirket, tur, tutar, aciklama)
      values (r.id, pol.sigortaci, 'sigorta_tazminat', v_odenebilir, 'İşletme sigortası hasar tazminatı #' || v_id);
    end if;
    if r.yon is not null then
      perform oyun.bildir(r.yon,
        case when pol.id is null then
          format('%s: "%s" şirketin %s ₺ hasar aldı. Poliçen yoktu, zararı şirket karşıladı. İş Dünyası › Sigorta''dan poliçe alabilirsin.',
                 v_olay, r.ad, oyun.tl(v_zarar))
        else
          format('%s: "%s" şirketin %s ₺ hasar aldı, sigortadan %s ₺ tazminat ödendi.',
                 v_olay, r.ad, oyun.tl(v_zarar), oyun.tl(v_odenebilir)) end, now());
    end if;
    v_sayi := v_sayi + 1;
  end loop;
  return jsonb_build_object('durum','tamam','tarih', v_gun, 'hasar_sayisi', v_sayi);
end $$;

-- ───────────────────────── 7) Müdahale kararı (RPC) ─────────────────────────
create or replace function public.afet_mudahale_uygula(p_afet bigint, p_secim text)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare
  u uuid := auth.uid(); t timestamptz := oyun.simdi();
  a oyun.sigorta_sehir_afetleri; k oyun.afet_mudahale_katalog;
  v_maliyet numeric; v_kaynak text; v_ad text; v_kisi text; v_bel numeric;
begin
  if u is null or not exists (select 1 from oyun.profiller where id = u and not yasakli) then
    raise exception 'Oturum gerekli.';
  end if;
  select * into a from oyun.sigorta_sehir_afetleri where id = p_afet for update;
  if a.id is null then raise exception 'Afet kaydı bulunamadı.'; end if;
  if a.durum <> 'mudahale' or a.mudahale_son is null or a.mudahale_son <= t then
    raise exception 'Müdahale süresi doldu; bu afet için artık karar verilemez.';
  end if;
  select * into k from oyun.afet_mudahale_katalog where kod = p_secim and aktif;
  if k.kod is null then raise exception 'Geçersiz müdahale seçeneği.'; end if;
  select ad into v_ad from oyun.iller where id = a.il_id;
  if k.makam = 'bel' then
    if not exists (select 1 from oyun.makamlar m where m.tur = 'bel' and m.il_id = a.il_id
                     and m.bit is null and m.user_id = u) then
      raise exception 'Bu kararı yalnız %s Belediye Başkanı verebilir.', v_ad;
    end if;
  else
    if not ((oyun.il_valisi(a.il_id)).hedef = u or oyun.bm_yetki(u, 'icisleri') is not null) then
      raise exception 'Bu kararı yalnız %s Valisi ya da İçişleri Bakanlığı verebilir.', v_ad;
    end if;
  end if;
  if exists (select 1 from oyun.afet_mudahale x where x.afet_id = a.id and x.makam = k.makam) then
    raise exception 'Bu makam adına müdahale kararı zaten verildi.';
  end if;
  v_maliyet := round(k.gun_kat * oyun.il_gelir(a.il_id), 6);
  if k.makam = 'bel' then
    select kasa into v_bel from oyun.il_durum where il_id = a.il_id for update;
    if coalesce(v_bel, 0) < v_maliyet then
      raise exception 'Belediye kasası yetersiz: %s milyar ₺ gerekli, kasada %s milyar ₺ var.',
        oyun.bm_sayi(v_maliyet, 2), oyun.bm_sayi(coalesce(v_bel, 0), 2);
    end if;
    update oyun.il_durum set kasa = kasa - v_maliyet,
           memnuniyet = oyun.sinir(memnuniyet + k.mem, 0, 100) where il_id = a.il_id;
    insert into oyun.belediye_sehir_hareket(il_id, tur, tutar, aciklama, zaman)
    values (a.il_id, 'afet', -v_maliyet, left(a.olay || ' · ' || k.ad, 170), t);
    v_kaynak := 'belediye';
  else
    v_kaynak := oyun.vali_veya_bakanlik_harca(u, a.il_id, v_maliyet, 'afet',
                  left(v_ad || ' ' || a.olay || ' · ' || k.ad, 300));
    update oyun.il_durum set memnuniyet = oyun.sinir(memnuniyet + k.mem, 0, 100) where il_id = a.il_id;
  end if;
  insert into oyun.afet_mudahale(afet_id, makam, user_id, secim, maliyet, azaltma, kaynak, zaman)
  values (a.id, k.makam, u, k.kod, v_maliyet, k.azaltma, v_kaynak, t);
  update oyun.sigorta_sehir_afetleri set azaltma = least(0.45, azaltma + k.azaltma) where id = a.id;
  select coalesce(ad_soyad, kad) into v_kisi from oyun.profiller where id = u;
  perform oyun.olay('afet',
    format('%s''daki %s için müdahale kararı: %s — %s. Maliyet: %s milyar ₺.',
           v_ad, lower(a.olay), coalesce(v_kisi, ''), k.ad, oyun.bm_sayi(v_maliyet, 2)),
    a.il_id, (select parti_id from oyun.profiller where id = u), t);
  perform oyun.bm_il_bildir(a.il_id,
    format('%s: %s için müdahale başlatıldı — %s. Beklenen hasar azalması toplam %%%s.',
           v_ad, lower(a.olay), k.ad,
           round(least(0.45, a.azaltma + k.azaltma) * 100)), t, u);
  return jsonb_build_object('tamam', true, 'secim', k.kod, 'maliyet', v_maliyet,
                            'kaynak', v_kaynak, 'azaltma', least(0.45, a.azaltma + k.azaltma));
end $$;

-- ───────────────────────── 8) Afet bağışı (RPC) ─────────────────────────
create or replace function public.afet_bagis_yap(p_afet bigint, p_tutar numeric)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare
  u uuid := auth.uid(); t timestamptz := oyun.simdi(); a oyun.sigorta_sehir_afetleri; v_ad text; v_top numeric;
begin
  if u is null or not exists (select 1 from oyun.profiller where id = u and not yasakli) then
    raise exception 'Oturum gerekli.';
  end if;
  if p_tutar is null or p_tutar <> round(p_tutar) or p_tutar < 1000 or p_tutar > 50000000 then
    raise exception 'Bağış tutarı 1.000 ₺ ile 50.000.000 ₺ arasında olmalı.';
  end if;
  select * into a from oyun.sigorta_sehir_afetleri where id = p_afet for update;
  if a.id is null then raise exception 'Afet kaydı bulunamadı.'; end if;
  if a.bagis_dagitildi or a.durum = 'kapandi' then
    raise exception 'Bu afetin yardım fonu kapandı.';
  end if;
  select ad into v_ad from oyun.iller where id = a.il_id;
  perform oyun.para_islem(u, -p_tutar, 'afet_bagis', v_ad || ' afet yardım fonuna bağış', t);
  update oyun.sigorta_sehir_afetleri set bagis_fon = bagis_fon + p_tutar where id = a.id
    returning bagis_fon into v_top;
  insert into oyun.afet_bagis(afet_id, user_id, tutar, zaman) values (a.id, u, p_tutar, t);
  return jsonb_build_object('tamam', true, 'tutar', p_tutar, 'fon', v_top);
end $$;

-- ───────────────────────── 9) İşletme poliçesi 2.0 (RPC) ─────────────────────────
create or replace function public.sigorta_isletme_police_al2(
  p_isletme bigint, p_sigortaci bigint, p_teminat numeric, p_gun integer default 3)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare
  u uuid := auth.uid(); a oyun.sirketler; s oyun.sirketler;
  v_prim numeric; v_id bigint; risk numeric; borc numeric; v_tavan numeric; v_bit timestamptz;
begin
  if u is null or not exists (select 1 from oyun.profiller where id = u and not yasakli) then
    raise exception 'Oturum gerekli.';
  end if;
  if p_gun is null or p_gun not in (3, 7) then raise exception 'Poliçe süresi 3 ya da 7 gün olabilir.'; end if;
  if p_isletme is null or p_sigortaci is null or p_isletme = p_sigortaci or p_teminat is null
     or p_teminat <> round(p_teminat) or p_teminat < 10000 then
    raise exception 'Sigortacı, işletme ve en az 10.000 ₺ teminat seçimi gerekli.';
  end if;
  if not oyun.sirket_yonetici_mi(p_isletme, u) then
    raise exception 'Bu işletmeyi sigortalatma yetkin yok.';
  end if;
  perform pg_advisory_xact_lock(20261022, (p_isletme % 2147483647)::integer);
  select * into a from oyun.sirketler where id = p_isletme for update;
  select * into s from oyun.sirketler where id = p_sigortaci for update;
  if a.id is null or not a.aktif or a.sektor = 'banka' or s.id is null or not s.aktif
     or not exists (select 1 from oyun.eko_isletmeler i where i.sirket_id = s.id and i.tur = 'sigorta') then
    raise exception 'Aktif bir işletme ve lisanslı sigortacı seç.';
  end if;
  v_tavan := least(5000000, round(a.sermaye * 1.5));
  if p_teminat > v_tavan then
    raise exception 'Bu işletme için en yüksek teminat %s ₺ (sermayesinin 1,5 katı, tavan 5.000.000 ₺).', oyun.tl(v_tavan);
  end if;
  if exists (select 1 from oyun.sigorta_isletme_policeleri p where p.isletme = a.id and p.bit > now()) then
    raise exception 'Bu işletmenin zaten geçerli poliçesi var.';
  end if;
  select coalesce(sum(p.teminat), 0) into risk from oyun.sigorta_isletme_policeleri p
   where p.sigortaci = s.id and p.bit > now();
  select coalesce(sum(h.tazminat - h.odenen), 0) into borc from oyun.sigorta_isletme_hasarlari h
   join oyun.sigorta_isletme_policeleri p on p.id = h.police_id where p.sigortaci = s.id;
  if s.kasa < round((risk + p_teminat) * 0.70) + borc then
    raise exception 'Sigortacı şirketin bu teminatı karşılayacak rezervi yok (kasasında %s ₺ var, %s ₺ gerekiyor).',
      oyun.tl(s.kasa), oyun.tl(round((risk + p_teminat) * 0.70) + borc);
  end if;
  v_prim := greatest(case when p_gun = 7 then 600 else 300 end,
                     round(p_teminat * case when p_gun = 7 then 0.04 else 0.02 end));
  v_bit := now() + (p_gun || ' days')::interval;
  update oyun.sirketler set kasa = kasa - v_prim where id = a.id and kasa >= v_prim;
  if not found then raise exception 'İşletme kasasında poliçe primini ödeyecek para yok (% ₺ gerekli).', oyun.tl(v_prim); end if;
  update oyun.sirketler set kasa = kasa + v_prim where id = s.id;
  insert into oyun.sigorta_isletme_policeleri(sigortaci, isletme, yaptiran, prim, teminat, bit)
  values (s.id, a.id, u, v_prim, p_teminat, v_bit) returning id into v_id;
  insert into oyun.eko_islem_kayit(sirket_id, diger_sirket, oyuncu, tur, tutar, aciklama)
  values (a.id, s.id, u, 'sigorta_prim', -v_prim, p_gun || ' günlük işletme mal sigortası prim ödemesi');
  return jsonb_build_object('id', v_id, 'prim', v_prim, 'teminat', p_teminat, 'gun', p_gun, 'bit', v_bit);
end $$;

-- ───────────────────────── 10) Afet ve Sigorta Merkezi paneli (RPC) ─────────────────────────
create or replace function public.afet_merkezi_panel()
returns jsonb language plpgsql security definer set search_path to '' as $$
declare u uuid := auth.uid(); t timestamptz := oyun.simdi(); v_il smallint; sonuc jsonb;
begin
  if u is null or not exists (select 1 from oyun.profiller where id = u and not yasakli) then
    raise exception 'Oturum gerekli.';
  end if;
  select il_id into v_il from oyun.profiller where id = u;
  select jsonb_build_object(
    'simdi', t,
    'ilim', (select ad from oyun.iller where id = v_il),
    'acik', coalesce((select jsonb_agg(jsonb_build_object(
        'id', a.id, 'il', i.ad, 'il_id', a.il_id, 'olay', a.olay, 'kademe', a.kademe,
        'durum', a.durum, 'mudahale_son', a.mudahale_son, 'hasar_zamani', a.hasar_zamani,
        'azaltma', a.azaltma, 'bagis_fon', a.bagis_fon,
        'bel_yetkim', exists (select 1 from oyun.makamlar m where m.tur = 'bel' and m.il_id = a.il_id
                                and m.bit is null and m.user_id = u),
        'vali_yetkim', ((oyun.il_valisi(a.il_id)).hedef = u or oyun.bm_yetki(u, 'icisleri') is not null),
        'verilen', coalesce((select jsonb_agg(jsonb_build_object('makam', x.makam, 'ad', k.ad,
                      'kisi', (select coalesce(ad_soyad, kad) from oyun.profiller where id = x.user_id),
                      'maliyet', x.maliyet))
                    from oyun.afet_mudahale x join oyun.afet_mudahale_katalog k on k.kod = x.secim
                    where x.afet_id = a.id), '[]'::jsonb),
        'bagiscilar', coalesce((select jsonb_agg(jsonb_build_object(
                        'kisi', (select coalesce(ad_soyad, kad) from oyun.profiller where id = b.user_id),
                        'tutar', b.tutar) order by b.tutar desc)
                      from (select * from oyun.afet_bagis where afet_id = a.id order by tutar desc limit 20) b), '[]'::jsonb)
      ) order by a.id desc)
      from oyun.sigorta_sehir_afetleri a join oyun.iller i on i.id = a.il_id
      where a.durum in ('mudahale','hasar') and not a.bagis_dagitildi), '[]'::jsonb),
    'katalog', coalesce((select jsonb_agg(jsonb_build_object('kod', k.kod, 'makam', k.makam, 'ad', k.ad,
        'aciklama', k.aciklama, 'azaltma', k.azaltma, 'gun_kat', k.gun_kat) order by k.makam, k.sira)
      from oyun.afet_mudahale_katalog k where k.aktif), '[]'::jsonb),
    'gecmis', coalesce((select jsonb_agg(jsonb_build_object('il', i.ad, 'olay', a.olay, 'kademe', a.kademe,
        'gun', a.gun, 'etkilenen', a.etkilenen, 'zarar', a.toplam_zarar, 'tazminat', a.toplam_tazminat,
        'azaltma', a.azaltma) order by a.id desc)
      from (select * from oyun.sigorta_sehir_afetleri order by id desc limit 10) a
      join oyun.iller i on i.id = a.il_id), '[]'::jsonb),
    'sirketlerim', coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'ad', s.ad, 'sermaye', s.sermaye,
        'kasa', s.kasa, 'il', (select string_agg(distinct il.ad, ', ') from oyun.eko_isletmeler x
                                join oyun.iller il on il.id = x.il_id where x.sirket_id = s.id),
        'teminat_tavan', least(5000000, round(s.sermaye * 1.5)),
        'police', (select jsonb_build_object('teminat', p.teminat, 'prim', p.prim, 'bit', p.bit)
                   from oyun.sigorta_isletme_policeleri p where p.isletme = s.id and p.bit > t
                   order by p.id desc limit 1)) order by s.id)
      from oyun.sirketler s where s.aktif and s.sektor <> 'banka' and oyun.sirket_yonetici_mi(s.id, u)), '[]'::jsonb),
    'sigortacilar', coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'ad', s.ad, 'kasa', s.kasa,
        'teminat_yuku', coalesce((select sum(p.teminat) from oyun.sigorta_isletme_policeleri p
                                   where p.sigortaci = s.id and p.bit > t), 0)) order by s.kasa desc)
      from oyun.sirketler s join oyun.eko_isletmeler i on i.sirket_id = s.id
      where i.tur = 'sigorta' and s.aktif), '[]'::jsonb),
    'hasarlarim', coalesce((select jsonb_agg(jsonb_build_object('sirket', s.ad, 'olay', h.olay, 'gun', h.gun,
        'zarar', h.zarar, 'tazminat', h.tazminat, 'odenen', h.odenen) order by h.id desc)
      from (select hh.* from oyun.sigorta_isletme_hasarlari hh
             join oyun.sirketler ss on ss.id = hh.isletme
             where oyun.sirket_yonetici_mi(hh.isletme, u) order by hh.id desc limit 15) h
      join oyun.sirketler s on s.id = h.isletme), '[]'::jsonb)
  ) into sonuc;
  return sonuc;
end $$;

revoke all on function public.afet_mudahale_uygula(bigint, text) from public;
revoke all on function public.afet_bagis_yap(bigint, numeric) from public;
revoke all on function public.sigorta_isletme_police_al2(bigint, bigint, numeric, integer) from public;
revoke all on function public.afet_merkezi_panel() from public;
grant execute on function public.afet_mudahale_uygula(bigint, text) to authenticated, service_role;
grant execute on function public.afet_bagis_yap(bigint, numeric) to authenticated, service_role;
grant execute on function public.sigorta_isletme_police_al2(bigint, bigint, numeric, integer) to authenticated, service_role;
grant execute on function public.afet_merkezi_panel() to authenticated, service_role;

-- ───────────────────────── 11) Zamanlayıcı ─────────────────────────
-- Sunucu saati UTC; 17:00 UTC = 20:00 Türkiye. Afet ilanı akşam 20.00'de yapılır (tesis geliri 21.00'den ayrı saat).
do $$ begin
  perform cron.unschedule('afet-ilan') where exists (select 1 from cron.job where jobname = 'afet-ilan');
  perform cron.schedule('afet-ilan', '0 17 * * *', 'select oyun.afet_ilan_tick()');
  perform cron.unschedule('afet-hasar') where exists (select 1 from cron.job where jobname = 'afet-hasar');
  perform cron.schedule('afet-hasar', '*/5 * * * *', 'select oyun.afet_hasar_tick()');
end $$;
