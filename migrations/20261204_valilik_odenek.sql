-- =====================================================================
--  04.12.2026 · 2026.12.04-8  VALİLİK ÖDENEĞİ (gerçekçi bütçe yetkisi)
--  Şikâyet (İçişleri Bakanı, WhatsApp): "Valiler İçişleri Bakanı müdahale edemeden otomatik olarak harcama yapabiliyor.
--   Harcama talebi gelse, bakanlığın durumuna göre onay veya red versem. Dün 30 milyar olan bakanlık kasası valilerin
--   harcamalarıyla 5 milyara düştü."  Ölçüm: 03.12'de 17 il emri 18,5 milyar ₺ (bakanlığın günlük ödeneği 0,91 milyar).
--  İstek (Ercan): "Bunu da düzenle, gerçekçi olsun. Valilerin yapabileceği hizmetler, protokoller vs de öyle olsun."
--
--  Gerçekte: valilikler bakanlık kasasını doğrudan kullanmaz. İçişleri Bakanlığı bütçesindeki ödenek "il emrine"
--  gönderilir (ödenek gönderme belgesi); vali ancak iline gönderilen ödenek kadar harcama yapar. Ödenek yetmezse
--  valilik gerekçeli "ek ödenek talebi" yazar, bakanlık bütçe durumuna göre kabul eder, kısmen kabul eder ya da reddeder.
--  Kullanılmayan ödeneği bakanlık geri çekebilir. Takviye güvenlik kuvveti de valinin kendi kararıyla gelmez;
--  vali bakanlıktan ister, bakanlık gönderir (gideri bakanlık karşılar).
--
--  Kurallar:
--   1) Her ilin "valilik ödeneği" kasası var (oyun.valilik_butce, milyar ₺; bakanlık kasasıyla aynı birim). Kasa ile
--      kalır, vali değişince yeni valiye geçer. Başlangıçta 0: para yoktan yaratılmaz, bakanlık gönderir.
--   2) Vali harcamaları (il emirleri, görev kararları, eylemlere sert önlem) yalnız bu kasadan. Yetmezse hata mesajı
--      ödenek istemeyi söyler. Bakan/Cumhurbaşkanı kendi verdiği il emri ve sert önlemi eskisi gibi bakanlık kasasından öder.
--   3) Ödenek talebi (vali): 0,05–5 milyar ₺, en az 30 karakter gerekçe, ilde aynı anda tek açık talep, 48 saat içinde
--      karar verilmezse düşer (süresiz bekleyen kayıt yok). Takviye güvenlik talebi de aynı masadan gelir.
--   4) Karar: İçişleri Bakanı (yoksa yürütmede vekâlet eden; bakanlık boşsa Cumhurbaşkanı). Kabul / kısmi kabul / ret,
--      not yazılabilir. Bakan dilediği ile talepsiz ödenek gönderebilir ve kullanılmayan ödeneği geri çekebilir.
--   5) Bedeller gerçekçi: rutin valilik işleri (tören, ziyaret, kurul, denetim, rapor, CİMER, halk günü) bedelsiz;
--      il emirleri ve görev seçeneklerinin bedeli eskisinin yaklaşık onda biri (bir il emri ≈ 0,03–0,13 milyar ₺).
--      Afet görevine bedelsiz seçenek eklenir ("koordinasyon toplantısı"), ödeneği olmayan vali de görevi yapabilir.
--   6) Bakanlık hareketlerinde açıklama gerçek olur: "<İl> Valiliğine ödenek gönderildi (talep #n)".
--  Ölçek (81 il, binlerce oyuncu): tablolar il başına tek satır; talepler il başına tek açık; zamanlayıcı adımı 10 dakikada
--  bir yalnız süresi dolan talepleri kapatır. Oyuncu verisi ve geçmiş hareketler değişmez; tekrar çalıştırmak güvenlidir.
-- =====================================================================

create table if not exists oyun.valilik_butce (
  il_id smallint primary key references oyun.iller(id),
  kasa numeric not null default 0 check (kasa >= 0 and kasa < 'Infinity'::numeric),
  guncel timestamptz not null default now()
);
create table if not exists oyun.valilik_hareket (
  id bigserial primary key,
  il_id smallint not null references oyun.iller(id),
  zaman timestamptz not null default now(),
  tutar numeric not null,
  bakiye numeric not null,
  tur text not null,
  aciklama text,
  user_id uuid
);
create index if not exists valilik_hareket_il_idx on oyun.valilik_hareket(il_id, id desc);
create table if not exists oyun.valilik_talep (
  id bigserial primary key,
  il_id smallint not null references oyun.iller(id),
  vali uuid not null,
  atama_id bigint,
  tur text not null default 'odenek' check (tur in ('odenek','takviye')),
  tutar numeric not null default 0,
  gerekce text not null,
  durum text not null default 'bekliyor' check (durum in ('bekliyor','kabul','kismi','red','dustu','iptal')),
  olusturma timestamptz not null default now(),
  son timestamptz not null,
  karar_veren uuid,
  karar_at timestamptz,
  karar_notu text,
  onaylanan numeric
);
create unique index if not exists valilik_talep_tek_acik on oyun.valilik_talep(il_id) where durum = 'bekliyor';
create index if not exists valilik_talep_durum_idx on oyun.valilik_talep(durum, son);
create index if not exists valilik_talep_il_idx on oyun.valilik_talep(il_id, id desc);

alter table oyun.valilik_butce enable row level security;
alter table oyun.valilik_hareket enable row level security;
alter table oyun.valilik_talep enable row level security;
revoke all on oyun.valilik_butce, oyun.valilik_hareket, oyun.valilik_talep from public, anon, authenticated;

-- ---------------------------------------------------------------- yardımcılar
create or replace function oyun.valilik_kasa_degis(p_il integer, p_tutar numeric, p_tur text, p_aciklama text, p_user uuid)
returns numeric language plpgsql security definer set search_path = '' as $$
declare v numeric; ilad text;
begin
  insert into oyun.valilik_butce(il_id) values (p_il) on conflict do nothing;
  select kasa into v from oyun.valilik_butce where il_id = p_il for update;
  if p_tutar < 0 and v + p_tutar < -0.0000001 then
    select ad into ilad from oyun.iller where id = p_il;
    raise exception '% Valiliği ödeneği yetersiz (% milyar ₺ gerekli, ödenekte % milyar ₺ var). Valilik › Bütçe ekranından İçişleri Bakanlığından ek ödenek iste ya da bedelsiz bir karar seç.',
      ilad, oyun.bm_sayi(-p_tutar, 2), oyun.bm_sayi(v, 2);
  end if;
  update oyun.valilik_butce set kasa = greatest(0, kasa + p_tutar), guncel = now() where il_id = p_il returning kasa into v;
  insert into oyun.valilik_hareket(il_id, zaman, tutar, bakiye, tur, aciklama, user_id)
  values (p_il, oyun.simdi(), p_tutar, v, p_tur, left(p_aciklama, 300), p_user);
  return v;
end $$;
revoke all on function oyun.valilik_kasa_degis(integer, numeric, text, text, uuid) from public, anon, authenticated;

-- Harcamayı yapan kişi o ilin görevdeki valisiyse ve bakan/CB değilse valilik ödeneğinden, değilse bakanlık kasasından.
create or replace function oyun.vali_veya_bakanlik_harca(p_user uuid, p_il integer, p_tutar numeric, p_tur text, p_aciklama text)
returns text language plpgsql security definer set search_path = '' as $$
begin
  if coalesce(p_tutar, 0) <= 0 then return 'yok'; end if;
  if p_user is not null and not oyun.sokak_yonetebilir(p_user) and oyun.bm_yetki(p_user, 'icisleri') is null
     and exists (select 1 from oyun.icisleri_atama a where a.hedef = p_user and a.tur = 'vali' and a.il_id = p_il
                   and a.durum = 'aktif' and (a.bitis is null or a.bitis > oyun.simdi())) then
    perform oyun.valilik_kasa_degis(p_il, -p_tutar, p_tur, p_aciklama, p_user);
    return 'valilik';
  end if;
  perform oyun.bm_kasa_harca('icisleri', p_tutar, p_tur, p_aciklama);
  return 'bakanlik';
end $$;
revoke all on function oyun.vali_veya_bakanlik_harca(uuid, integer, numeric, text, text) from public, anon, authenticated;

-- Ödenek kararını kim verir: İçişleri Bakanı / vekâlet eden; bakanlık hem bakansız hem vekilsizse Cumhurbaşkanı.
create or replace function oyun.valilik_odenek_yetkili(u uuid) returns boolean
language sql stable set search_path = '' as $$
  select u is not null and (
    oyun.bm_yetki(u, 'icisleri') is not null
    or (exists (select 1 from oyun.makamlar m where m.user_id = u and m.tur = 'cb' and m.bit is null)
        and not exists (select 1 from oyun.makamlar m where m.tur = 'bakan' and m.bakanlik = 'icisleri' and m.bit is null)))
$$;
revoke all on function oyun.valilik_odenek_yetkili(uuid) from public, anon;

create or replace function oyun.valilik_karar_bildir_bakan(p_metin text) returns void
language sql security definer set search_path = '' as $$
  select oyun.bildir(z.user_id, p_metin, oyun.simdi()) from (
    select m.user_id from oyun.makamlar m where m.tur = 'bakan' and m.bakanlik = 'icisleri' and m.bit is null
    union
    select m.user_id from oyun.makamlar m where m.tur = 'cb' and m.bit is null
      and not exists (select 1 from oyun.makamlar b where b.tur = 'bakan' and b.bakanlik = 'icisleri' and b.bit is null)) z
$$;
revoke all on function oyun.valilik_karar_bildir_bakan(text) from public, anon, authenticated;

-- ---------------------------------------------------------------- İL EMRİ: gerçekçi bedel, doğru kasa
create or replace function oyun.il_emir_bedel(p_tur text) returns numeric language sql immutable set search_path = '' as $$
  -- pazar ₺ (eski tablo birimi); milyara çevirmek için / oyun.pazar_tl_milyar()
  select case p_tur when 'devriye' then 15000 when 'takviye' then 60000 when 'uzlasma' then 5000
    when 'afet_hazirlik' then 20000 when 'trafik' then 12000 when 'piyasa' then 8000 when 'kis' then 20000 else 15000 end::numeric
$$;
create or replace function oyun.il_emir_ad(p_tur text) returns text language sql immutable set search_path = '' as $$
  select case p_tur when 'devriye' then 'devriye ve asayiş' when 'takviye' then 'takviye güvenlik kuvveti' when 'uzlasma' then 'uzlaşma masası'
    when 'afet_hazirlik' then 'afet tatbikatı ve hazırlık' when 'trafik' then 'trafik denetimi' when 'piyasa' then 'fiyat ve piyasa denetimi'
    else 'kış tedbirleri' end
$$;

-- Emri uygular (bedeli çağıran öder). Takviye onayında da kullanılır.
create or replace function oyun.il_emir_uygula(x oyun.icisleri_atama, p_tur text, p_gerekce text, p_yapan uuid, p_kaynak text)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare t timestamptz := oyun.simdi(); maliyet numeric := oyun.il_emir_bedel(p_tur); ad text := oyun.il_emir_ad(p_tur); ilad text; n bigint; nereden text;
begin
  select i.ad into ilad from oyun.iller i where i.id = x.il_id;
  if p_kaynak = 'bakanlik' then
    perform oyun.bm_kasa_harca('icisleri', maliyet / oyun.pazar_tl_milyar(), 'gider', format('%s Valiliği · %s (Bakanlık kararı)', ilad, ad));
    nereden := 'bakanlik';
  else
    nereden := oyun.vali_veya_bakanlik_harca(p_yapan, x.il_id, maliyet / oyun.pazar_tl_milyar(), 'gider', format('%s Valiliği · %s', ilad, ad));
  end if;
  if p_tur = 'devriye' then perform oyun.vali_etki(x.il_id, 0.3, 0.2);
  elsif p_tur = 'takviye' then perform oyun.vali_etki(x.il_id, -0.5, 0.6);
  elsif p_tur = 'uzlasma' then perform oyun.vali_etki(x.il_id, 0.8, 0);
  elsif p_tur = 'afet_hazirlik' then perform oyun.vali_etki(x.il_id, 0.1, 0.4);
  elsif p_tur = 'trafik' then perform oyun.vali_etki(x.il_id, 0.2, 0.2);
  elsif p_tur = 'piyasa' then perform oyun.vali_etki(x.il_id, 0.5, 0);
  else perform oyun.vali_etki(x.il_id, 0.3, 0.2);
  end if;
  insert into oyun.icisleri_il_emir(atama_id, il_id, yapan, tur, gerekce, maliyet, tarih)
  values (x.id, x.il_id, p_yapan, p_tur, btrim(p_gerekce), maliyet, t) returning id into n;
  update oyun.icisleri_atama set son_karar = t where id = x.id;
  perform oyun.gazete_ekle('duyuru', 'İl emri #' || n,
    ilad || ' Valiliği ' || ad || ' kararı' || case when p_kaynak = 'bakanlik' then ' (İçişleri Bakanlığı onayıyla)' else '' end || ': ' || btrim(p_gerekce), n, t);
  return jsonb_build_object('tamam', true, 'id', n, 'maliyet', maliyet, 'milyar', round(maliyet / oyun.pazar_tl_milyar(), 3), 'kasa', nereden);
end $$;
revoke all on function oyun.il_emir_uygula(oyun.icisleri_atama, text, text, uuid, text) from public, anon, authenticated;

create or replace function public.icisleri_il_emir_ver(p_atama bigint, p_tur text, p_gerekce text)
 returns jsonb language plpgsql security definer set search_path to '' as $function$
/* VALILIK_ODENEK */
declare u uuid := auth.uid(); x oyun.icisleri_atama; t timestamptz := oyun.simdi(); bakan boolean;
begin
  if u is null or p_tur not in ('devriye','takviye','uzlasma','afet_hazirlik','trafik','piyasa','kis')
     or char_length(btrim(coalesce(p_gerekce,''))) not between 25 and 1500 then raise exception 'Geçerli emir ve en az 25 karakter gerekçe gerekli'; end if;
  perform pg_advisory_xact_lock(77118, 1);
  select * into x from oyun.icisleri_atama where id = p_atama for update;
  bakan := oyun.bm_yetki(u, 'icisleri') is not null;
  if x.id is null or x.durum <> 'aktif' or x.bitis <= t or (x.hedef <> u and not bakan) then raise exception 'Aktif il görevi veya İçişleri yetkisi gerekli'; end if;
  if x.son_karar is not null and x.son_karar > t - interval '6 hours' then raise exception 'Bu il makamında iki emir arasında 6 saat gerekir'; end if;
  if p_tur = 'takviye' and not bakan then
    raise exception 'Takviye güvenlik kuvveti İçişleri Bakanlığından istenir. Valilik › Bütçe ekranından "Takviye iste" ile talep gönder; Bakanlık onaylarsa gideri Bakanlık karşılar.';
  end if;
  return oyun.il_emir_uygula(x, p_tur, p_gerekce, u, case when bakan then 'bakanlik' else 'vali' end);
end $function$;

-- ---------------------------------------------------------------- GÖREV KARARLARI: ödenekten + gerçekçi bedel
do $yama$
declare d text;
begin
  d := pg_get_functiondef('public.vali_gorev_tamamla(bigint,text,text)'::regprocedure);
  if position('VALILIK_ODENEK' in d) > 0 then return; end if;
  if position('perform oyun.bm_kasa_harca(''icisleri'', maliyet / oyun.pazar_tl_milyar(), ''gider'',' in d) = 0 then
    raise exception 'vali_gorev_tamamla: yama noktası bulunamadı';
  end if;
  d := replace(d, 'perform oyun.bm_kasa_harca(''icisleri'', maliyet / oyun.pazar_tl_milyar(), ''gider'',',
                  'perform oyun.valilik_kasa_degis(g.il_id, -(maliyet / oyun.pazar_tl_milyar()), ''gider'', /* VALILIK_ODENEK */');
  d := replace(d, 'format(''%s Valiliği · %s (görev #%s)'', ilad, secad, g.id));',
                  'format(''%s Valiliği · %s (görev #%s)'', ilad, secad, g.id), p.id);');
  execute d;
end $yama$;

-- Sert önlem: vali uygularsa valilik ödeneğinden; CB/İçişleri Bakanı uygularsa bakanlık kasasından (eskisi gibi)
do $yama$
declare d text;
begin
  d := pg_get_functiondef('public.sokak_sert_islem(bigint,text,jsonb)'::regprocedure);
  if position('vali_veya_bakanlik_harca' in d) > 0 then return; end if;
  if position('perform oyun.bm_kasa_harca(''icisleri'',tut/oyun.pazar_tl_milyar(),''gider'',' in d) = 0 then
    raise notice 'sokak_sert_islem: yama noktası bulunamadı, atlandı'; return;
  end if;
  d := replace(d, 'perform oyun.bm_kasa_harca(''icisleri'',tut/oyun.pazar_tl_milyar(),''gider'',',
                  'perform oyun.vali_veya_bakanlik_harca(u, x.il_id, tut/oyun.pazar_tl_milyar(),''gider'',');
  execute d;
end $yama$;

-- Görev seçenek bedelleri gerçekçi (≈ onda bir); afet görevine bedelsiz seçenek
update oyun.vali_gorev_tur gt set secenekler = (
    select coalesce(jsonb_agg(case when coalesce((e->>'maliyet')::numeric, 0) > 0
                                   then jsonb_set(e, '{maliyet}', to_jsonb(round((e->>'maliyet')::numeric / 10))) else e end order by o), '[]'::jsonb)
      from jsonb_array_elements(gt.secenekler) with ordinality s(e, o))
 where exists (select 1 from jsonb_array_elements(gt.secenekler) e where coalesce((e->>'maliyet')::numeric, 0) > 1000)
   and not coalesce(gt.secenekler @> '[{"kod":"koordinasyon"}]', false);
update oyun.vali_gorev_tur set secenekler = secenekler || '[{"ad":"Afet koordinasyon toplantısı ve kamuoyu bilgilendirmesi","kod":"koordinasyon","gelisim":0,"maliyet":0,"aciklama":"İl afet ve acil durum merkezinde kurumlarla durum değerlendirmesi; ödenek gerektirmez","memnuniyet":0.2}]'::jsonb
 where kod = 'afet' and not secenekler @> '[{"kod":"koordinasyon"}]';

-- Boş not boş kalsın (metin_temizle boş metinde hata verir)
create or replace function oyun.not_temizle(p text, n integer) returns text language plpgsql set search_path = '' as $$
begin
  if nullif(btrim(coalesce(p, '')), '') is null then return null; end if;
  return nullif(oyun.metin_temizle(btrim(p), n), '');
end $$;

-- ---------------------------------------------------------------- RPC: vali tarafı
create or replace function public.valilik_butce() returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); x oyun.icisleri_atama; yetki boolean; r jsonb := '{}'::jsonb;
begin
  if p.id is null then raise exception 'Oturum bulunamadı.'; end if;
  x := oyun.vali_atama(p.id);
  yetki := oyun.valilik_odenek_yetkili(p.id);
  r := jsonb_build_object('simdi', t, 'olcek', oyun.pazar_tl_milyar(),
    'bedeller', (select jsonb_object_agg(k, round(oyun.il_emir_bedel(k) / oyun.pazar_tl_milyar(), 3))
                   from unnest(array['devriye','takviye','uzlasma','afet_hazirlik','trafik','piyasa','kis']) k),
    'limit', jsonb_build_object('en_az', 0.05, 'en_cok', 5, 'sure_saat', 48), 'yetkili', yetki);
  if x.id is not null then
    r := r || jsonb_build_object('vali', jsonb_build_object('il_id', x.il_id, 'il', (select ad from oyun.iller where id = x.il_id),
      'kasa', round(coalesce((select kasa from oyun.valilik_butce where il_id = x.il_id), 0), 3),
      'acik', (select to_jsonb(v) - 'vali' - 'atama_id' from oyun.valilik_talep v where v.il_id = x.il_id and v.durum = 'bekliyor' limit 1),
      'talepler', (select coalesce(jsonb_agg(to_jsonb(v) - 'vali' - 'atama_id' || jsonb_build_object('karar_veren_ad', oyun.kad(v.karar_veren)) order by v.id desc), '[]'::jsonb)
                     from (select * from oyun.valilik_talep where il_id = x.il_id order by id desc limit 10) v),
      'hareketler', (select coalesce(jsonb_agg(jsonb_build_object('zaman', h.zaman, 'tutar', round(h.tutar, 3), 'bakiye', round(h.bakiye, 3), 'tur', h.tur, 'aciklama', h.aciklama) order by h.id desc), '[]'::jsonb)
                     from (select * from oyun.valilik_hareket where il_id = x.il_id order by id desc limit 25) h)));
  end if;
  if yetki then
    r := r || jsonb_build_object('bakanlik', jsonb_build_object(
      'kasa', round(coalesce((select kasa from oyun.bakanlik_kasa where kod = 'icisleri'), 0), 3),
      'bekleyen', (select coalesce(jsonb_agg(jsonb_build_object('id', v.id, 'il_id', v.il_id, 'il', i.ad, 'vali', oyun.kad(v.vali), 'tur', v.tur, 'tutar', v.tutar,
                        'gerekce', v.gerekce, 'olusturma', v.olusturma, 'son', v.son,
                        'il_kasa', round(coalesce(b.kasa, 0), 3)) order by v.son), '[]'::jsonb)
                     from oyun.valilik_talep v join oyun.iller i on i.id = v.il_id left join oyun.valilik_butce b on b.il_id = v.il_id
                    where v.durum = 'bekliyor' and v.son > t),
      'iller', (select coalesce(jsonb_agg(jsonb_build_object('il_id', i.id, 'il', i.ad, 'vali', oyun.kad(a.hedef), 'kasa', round(coalesce(b.kasa, 0), 3),
                        'harcanan_7g', round(coalesce((select -sum(h.tutar) from oyun.valilik_hareket h where h.il_id = i.id and h.tutar < 0 and h.tur = 'gider' and h.zaman > t - interval '7 days'), 0), 3))
                        order by coalesce(b.kasa, 0) desc, i.ad), '[]'::jsonb)
                  from oyun.iller i
                  left join oyun.valilik_butce b on b.il_id = i.id
                  left join lateral (select a.hedef from oyun.icisleri_atama a where a.il_id = i.id and a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > t) order by a.id desc limit 1) a on true
                 where a.hedef is not null or coalesce(b.kasa, 0) > 0),
      'son_kararlar', (select coalesce(jsonb_agg(jsonb_build_object('id', v.id, 'il', i.ad, 'tur', v.tur, 'tutar', v.tutar, 'onaylanan', v.onaylanan, 'durum', v.durum,
                        'karar_at', v.karar_at, 'karar_veren', oyun.kad(v.karar_veren)) order by v.id desc), '[]'::jsonb)
                     from (select * from oyun.valilik_talep where durum <> 'bekliyor' order by id desc limit 15) v join oyun.iller i on i.id = v.il_id)));
  end if;
  return r;
end $$;

create or replace function public.vali_odenek_iste(p_tur text, p_tutar numeric, p_gerekce text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); x oyun.icisleri_atama; g text; n bigint; ilad text; tut numeric;
begin
  if p.id is null or coalesce(p.yasakli, false) then raise exception 'Bu işlem için yetkin yok.'; end if;
  x := oyun.vali_atama(p.id);
  if x.id is null then raise exception 'Görevde olduğun bir valilik yok.'; end if;
  if coalesce(p_tur, 'odenek') not in ('odenek','takviye') then raise exception 'Geçersiz talep türü.'; end if;
  g := btrim(coalesce(p_gerekce, ''));
  if char_length(g) < 30 then raise exception 'Gerekçe en az 30 karakter olmalı: ödeneği ne için, hangi işte kullanacaksın?'; end if;
  g := oyun.metin_temizle(g, 1500);
  if oyun.kufurlu(g) then raise exception 'Metinde uygunsuz bir ifade var.'; end if;
  if p_tur = 'odenek' then
    tut := round(coalesce(p_tutar, 0), 2);
    if tut < 0.05 or tut > 5 then raise exception 'Ödenek talebi 0,05 ile 5 milyar ₺ arasında olmalı.'; end if;
  else
    tut := round(oyun.il_emir_bedel('takviye') / oyun.pazar_tl_milyar(), 3);
    if x.son_karar is not null and x.son_karar > t - interval '6 hours' then raise exception 'Bu il makamında iki emir arasında 6 saat gerekir; takviye talebi de bir il emridir.'; end if;
  end if;
  perform pg_advisory_xact_lock(hashtext('valilik_talep'), x.il_id);
  if exists (select 1 from oyun.valilik_talep where il_id = x.il_id and durum = 'bekliyor') then
    raise exception 'İlinin karar bekleyen bir talebi var. Bakanlık karar verince ya da süresi dolunca yenisini yazabilirsin.';
  end if;
  select ad into ilad from oyun.iller where id = x.il_id;
  insert into oyun.valilik_talep(il_id, vali, atama_id, tur, tutar, gerekce, olusturma, son)
  values (x.il_id, p.id, x.id, p_tur, tut, g, t, t + interval '48 hours') returning id into n;
  perform oyun.valilik_karar_bildir_bakan(format('%s Valiliği %s · %s milyar ₺. Gerekçe: %s — Valilik › Ödenekler ekranından karar ver (48 saat).',
    ilad, case when p_tur = 'takviye' then 'takviye güvenlik kuvveti istedi' else 'ek ödenek istedi' end, oyun.bm_sayi(tut, 2), left(g, 200)));
  return jsonb_build_object('tamam', true, 'id', n, 'tutar', tut, 'son', t + interval '48 hours');
end $$;

create or replace function public.vali_odenek_geri_cek(p_talep bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim();
begin
  update oyun.valilik_talep set durum = 'iptal', karar_at = oyun.simdi(), karar_veren = p.id, karar_notu = 'Vali talebi geri çekti.'
   where id = p_talep and vali = p.id and durum = 'bekliyor';
  if not found then raise exception 'Geri çekilecek açık talep bulunamadı.'; end if;
  return jsonb_build_object('tamam', true);
end $$;

-- ---------------------------------------------------------------- RPC: bakanlık tarafı
create or replace function public.icisleri_odenek_karar(p_talep bigint, p_kabul boolean, p_tutar numeric default null, p_not text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); v oyun.valilik_talep; ilad text; tut numeric; nt text; x oyun.icisleri_atama; r jsonb;
begin
  if not oyun.valilik_odenek_yetkili(p.id) then raise exception 'Valilik ödeneklerine İçişleri Bakanı karar verir.'; end if;
  select * into v from oyun.valilik_talep where id = p_talep for update;
  if v.id is null then raise exception 'Talep bulunamadı.'; end if;
  if v.durum <> 'bekliyor' then raise exception 'Bu talep zaten sonuçlandı.'; end if;
  if v.son <= t then
    update oyun.valilik_talep set durum = 'dustu' where id = v.id;
    raise exception 'Talebin 48 saatlik süresi dolmuş.';
  end if;
  nt := oyun.not_temizle(p_not, 600);
  select ad into ilad from oyun.iller where id = v.il_id;
  if not coalesce(p_kabul, false) then
    update oyun.valilik_talep set durum = 'red', karar_veren = p.id, karar_at = t, karar_notu = nt where id = v.id;
    perform oyun.bildir(v.vali, format('İçişleri Bakanlığı %s talebini reddetti%s', case when v.tur = 'takviye' then 'takviye güvenlik' else oyun.bm_sayi(v.tutar, 2) || ' milyar ₺ ödenek' end,
      coalesce(': ' || nt, '.')), t);
    return jsonb_build_object('tamam', true, 'durum', 'red');
  end if;
  if v.tur = 'takviye' then
    select * into x from oyun.icisleri_atama where il_id = v.il_id and tur = 'vali' and durum = 'aktif' and (bitis is null or bitis > t) order by id desc limit 1 for update;
    if x.id is null then raise exception 'İlde görevde vali yok; takviye talebi geçersiz.'; end if;
    r := oyun.il_emir_uygula(x, 'takviye', v.gerekce, p.id, 'bakanlik');
    update oyun.valilik_talep set durum = 'kabul', karar_veren = p.id, karar_at = t, karar_notu = nt, onaylanan = (r->>'milyar')::numeric where id = v.id;
    perform oyun.bildir(v.vali, format('İçişleri Bakanlığı takviye güvenlik kuvveti talebini onayladı; kuvvet %s iline sevk edildi (gideri Bakanlık karşıladı)%s', ilad, coalesce('. Not: ' || nt, '.')), t);
    return jsonb_build_object('tamam', true, 'durum', 'kabul');
  end if;
  tut := round(coalesce(p_tutar, v.tutar), 2);
  if tut <= 0 or tut > v.tutar then raise exception 'Onaylanan tutar 0 ile talep edilen % milyar ₺ arasında olmalı.', oyun.bm_sayi(v.tutar, 2); end if;
  perform oyun.bm_kasa_harca('icisleri', tut, 'odenek', format('%s Valiliğine ödenek gönderildi (talep #%s)', ilad, v.id));
  perform oyun.valilik_kasa_degis(v.il_id, tut, 'odenek', format('İçişleri Bakanlığı ödenek gönderdi (talep #%s)', v.id), p.id);
  update oyun.valilik_talep set durum = case when tut < v.tutar then 'kismi' else 'kabul' end, karar_veren = p.id, karar_at = t, karar_notu = nt, onaylanan = tut where id = v.id;
  perform oyun.bildir(v.vali, format('İçişleri Bakanlığı ödenek talebini %s: %s milyar ₺ %s Valiliği ödeneğine aktarıldı%s',
    case when tut < v.tutar then 'kısmen kabul etti' else 'kabul etti' end, oyun.bm_sayi(tut, 2), ilad, coalesce('. Not: ' || nt, '.')), t);
  return jsonb_build_object('tamam', true, 'durum', case when tut < v.tutar then 'kismi' else 'kabul' end, 'tutar', tut);
end $$;

create or replace function public.icisleri_odenek_gonder(p_il integer, p_tutar numeric, p_not text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); ilad text; tut numeric := round(coalesce(p_tutar, 0), 2); vali uuid;
begin
  if not oyun.valilik_odenek_yetkili(p.id) then raise exception 'Valiliklere ödeneği İçişleri Bakanı gönderir.'; end if;
  select ad into ilad from oyun.iller where id = p_il;
  if ilad is null then raise exception 'İl bulunamadı.'; end if;
  if tut < 0.01 or tut > 20 then raise exception 'Gönderilecek ödenek 0,01 ile 20 milyar ₺ arasında olmalı.'; end if;
  perform oyun.bm_kasa_harca('icisleri', tut, 'odenek', format('%s Valiliğine ödenek gönderildi', ilad));
  perform oyun.valilik_kasa_degis(p_il, tut, 'odenek', 'İçişleri Bakanlığı ödenek gönderdi' || coalesce(' · ' || oyun.not_temizle(p_not, 200), ''), p.id);
  select hedef into vali from oyun.icisleri_atama where il_id = p_il and tur = 'vali' and durum = 'aktif' and (bitis is null or bitis > t) order by id desc limit 1;
  if vali is not null and vali <> p.id then
    perform oyun.bildir(vali, format('İçişleri Bakanlığı %s Valiliğine %s milyar ₺ ödenek gönderdi. Valilik › Bütçe.', ilad, oyun.bm_sayi(tut, 2)), t);
  end if;
  return jsonb_build_object('tamam', true, 'tutar', tut);
end $$;

create or replace function public.icisleri_odenek_geri_al(p_il integer, p_tutar numeric, p_not text default null) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); ilad text; tut numeric; v numeric; vali uuid;
begin
  if not oyun.valilik_odenek_yetkili(p.id) then raise exception 'Ödeneği yalnız İçişleri Bakanı geri çekebilir.'; end if;
  select ad into ilad from oyun.iller where id = p_il;
  if ilad is null then raise exception 'İl bulunamadı.'; end if;
  select kasa into v from oyun.valilik_butce where il_id = p_il for update;
  tut := case when p_tutar is null or p_tutar >= coalesce(v, 0) then v else round(p_tutar, 3) end;
  if tut is null or tut <= 0 then raise exception 'Bu valilikte geri çekilecek ödenek yok.'; end if;
  perform oyun.valilik_kasa_degis(p_il, -tut, 'iade', 'Kullanılmayan ödenek İçişleri Bakanlığınca geri çekildi' || coalesce(' · ' || oyun.not_temizle(p_not, 200), ''), p.id);
  perform oyun.bm_neden('odenek_iade', format('%s Valiliğinden kullanılmayan ödenek geri alındı', ilad));
  update oyun.bakanlik_kasa set kasa = kasa + tut where kod = 'icisleri';
  perform oyun.bm_neden(null, null);
  select hedef into vali from oyun.icisleri_atama where il_id = p_il and tur = 'vali' and durum = 'aktif' and (bitis is null or bitis > t) order by id desc limit 1;
  if vali is not null and vali <> p.id then
    perform oyun.bildir(vali, format('İçişleri Bakanlığı %s Valiliği ödeneğinden %s milyar ₺ geri çekti.', ilad, oyun.bm_sayi(tut, 2)), t);
  end if;
  return jsonb_build_object('tamam', true, 'tutar', tut);
end $$;

-- Süresi dolan talepler kapanır (süresiz bekleyen kayıt yok)
create or replace function oyun.valilik_talep_tick() returns integer
language plpgsql security definer set search_path = '' as $$
declare n int := 0; r record;
begin
  for r in update oyun.valilik_talep set durum = 'dustu', karar_notu = '48 saat içinde karar verilmedi.'
            where durum = 'bekliyor' and son <= oyun.simdi() returning vali, tur, tutar loop
    n := n + 1;
    perform oyun.bildir(r.vali, format('%s talebine 48 saat içinde karar verilmediği için talep düştü. Gerekirse yeniden yazabilirsin.',
      case when r.tur = 'takviye' then 'Takviye güvenlik' else oyun.bm_sayi(r.tutar, 2) || ' milyar ₺ ödenek' end), oyun.simdi());
  end loop;
  return n;
end $$;
revoke all on function oyun.valilik_talep_tick() from public, anon, authenticated;
insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif)
values ('valilik_talep', 'select oyun.valilik_talep_tick()', 10, 4, 83, true)
on conflict (adim) do update set komut = excluded.komut, periyot_dk = excluded.periyot_dk;

revoke all on function public.valilik_butce() from public, anon;
revoke all on function public.vali_odenek_iste(text, numeric, text) from public, anon;
revoke all on function public.vali_odenek_geri_cek(bigint) from public, anon;
revoke all on function public.icisleri_odenek_karar(bigint, boolean, numeric, text) from public, anon;
revoke all on function public.icisleri_odenek_gonder(integer, numeric, text) from public, anon;
revoke all on function public.icisleri_odenek_geri_al(integer, numeric, text) from public, anon;
grant execute on function public.valilik_butce() to authenticated;
grant execute on function public.vali_odenek_iste(text, numeric, text) to authenticated;
grant execute on function public.vali_odenek_geri_cek(bigint) to authenticated;
grant execute on function public.icisleri_odenek_karar(bigint, boolean, numeric, text) to authenticated;
grant execute on function public.icisleri_odenek_gonder(integer, numeric, text) to authenticated;
grant execute on function public.icisleri_odenek_geri_al(integer, numeric, text) to authenticated;

-- Tek seferlik (04.12.2026, Ercan kararı): eski yüksek bedelle kesilen 17 il emrinin farkı İçişleri kasasına iade.
-- Canlıda uygulandı (16,635 milyar ₺); işaretli hareket varsa tekrar çalışmaz.
do $i$
declare eski numeric; yeni numeric; fark numeric;
begin
  if exists (select 1 from oyun.bakanlik_hareket where kod = 'icisleri' and aciklama like 'İl emirleri bedel farkı iadesi%') then return; end if;
  select sum(-h.tutar) into eski from oyun.bakanlik_hareket h where h.kod = 'icisleri' and h.aciklama like 'İl güvenlik ve uzlaşma emri #%';
  select sum(oyun.il_emir_bedel(e.tur)) / oyun.pazar_tl_milyar() into yeni from oyun.icisleri_il_emir e where e.maliyet >= 100000;
  fark := round(coalesce(eski, 0) - coalesce(yeni, 0), 3);
  if fark <= 0 then return; end if;
  perform oyun.bm_neden('iade', format('İl emirleri bedel farkı iadesi (17 emir, eski bedel %s → gerçekçi bedel %s milyar ₺; Ercan kararı 04.12.2026)', oyun.bm_sayi(eski, 2), oyun.bm_sayi(yeni, 2)));
  update oyun.bakanlik_kasa set kasa = kasa + fark where kod = 'icisleri';
  perform oyun.bm_neden(null, null);
end $i$;
