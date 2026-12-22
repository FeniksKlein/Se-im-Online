-- 22.12.2026 · Belediye başkanı BÜTÜN bakanlardan konusuna göre ödenek ister (Ercan). zz_20261222_belediye_yardim.sql'in devamı.
-- Konu → bakanlık eşlemesi bakanlığın ADINDAN bulunur (bakanlık açılıp kapansa, birleşse de çalışır). Bakanlığı kapalı temel konular Hazine ve Maliye'ye,
-- hiçbir konuyla eşleşmeyen bakanlığa 'genel' konusu düşer. Belediyenin 7 günlük sınırı bütün bakanlıklar için ORTAK. Her bakanlığa tek, toplam 3 bekleyen başvuru.
drop index if exists oyun.belediye_yardim_tek_bekleyen;
create unique index if not exists belediye_yardim_bekleyen_bak on oyun.belediye_yardim (il_id, bakanlik) where durum = 'bekliyor';

create or replace function oyun.by_konu_liste()
 returns table (konu text, ad text, kalip text, temel boolean, sira int) language sql immutable set search_path to ''
as $f$ values
  ('altyapi', 'Su, kanalizasyon ve altyapı', '(Çevre|Şehircilik)', true, 1),
  ('donusum', 'Kentsel dönüşüm ve yapı güvenliği', '(Çevre|Şehircilik)', true, 2),
  ('cevre', 'Çevre, atık ve yeşil alan', '(Çevre|Şehircilik)', true, 3),
  ('tarim', 'Tarım, sulama ve kırsal kalkınma', '(Tarım|Orman)', false, 4),
  ('ulasim', 'Yol ve toplu ulaşım', 'Ulaştırma', true, 5),
  ('afet', 'Afet hazırlığı ve onarım', '(İçişleri|Afet)', true, 6),
  ('guvenlik', 'İtfaiye, zabıta ve şehir güvenliği', 'İçişleri', false, 7),
  ('butce', 'Personel, borç ve zorunlu giderler', 'Maliye', true, 8),
  ('sosyal', 'Sosyal yardım ve hizmetler', '(Aile|Sosyal)', true, 9),
  ('istihdam', 'İstihdam ve meslek kursları', 'Çalışma', false, 10),
  ('saglik', 'Sağlık merkezi ve halk sağlığı', 'Sağlık', false, 11),
  ('egitim', 'Kreş, kütüphane ve okul çevresi', 'Eğitim', false, 12),
  ('kultur', 'Kültür merkezi, tarihî eser ve turizm', '(Kültür|Turizm)', false, 13),
  ('spor', 'Gençlik merkezi ve spor tesisi', '(Gençlik|Spor)', false, 14),
  ('sanayi', 'Sanayi bölgesi ve akıllı şehir', '(Sanayi|Teknoloji)', false, 15),
  ('ticaret', 'Esnaf, çarşı ve pazar yeri', 'Ticaret', false, 16),
  ('enerji', 'Enerji ve aydınlatma', 'Enerji', false, 17),
  ('dijital', 'Dijital belediyecilik', '(Dijital|Siber)', false, 18),
  ('adalet', 'Hukuki destek ve topluma kazandırma', 'Adalet', false, 19),
  ('savunma', 'Sığınak ve sivil savunma', 'Savunma', false, 20),
  ('disiliski', 'Kardeş şehir ve yurt dışı projeleri', 'Dışişleri', false, 21),
  ('genel', 'Genel hizmet projesi', null, false, 99)
$f$;

create or replace function oyun.by_konular()
 returns jsonb language sql immutable set search_path to ''
as $f$ select jsonb_object_agg(k.konu, k.ad) from oyun.by_konu_liste() k $f$;

create or replace function oyun.by_dagilim()
 returns table (kod text, konu text, sira int) language sql stable set search_path to ''
as $f$
  with b as materialized (select x.kod, x.ad from oyun.bakanliklar x where x.aktif),
       e as materialized (select b.kod, k.konu, k.sira from b join oyun.by_konu_liste() k on b.ad ~ k.kalip)
  select e.kod, e.konu, e.sira from e
  union all select b.kod, k.konu, k.sira from b, oyun.by_konu_liste() k where b.kod = 'maliye' and k.temel and not exists (select 1 from e where e.konu = k.konu)
  union all select b.kod, 'genel', 99 from b where not exists (select 1 from e where e.kod = b.kod)
$f$;

-- Bakanlık verilmediyse (eski ekran) konudan bulunur; verildiyse konunun o bakanlıkta olduğu doğrulanır.
create or replace function oyun.by_coz(p_kod text, p_konu text)
 returns text language plpgsql stable set search_path to ''
as $f$
declare v text;
begin
  if p_konu is null or not oyun.by_konular() ? p_konu then raise exception 'Ödeneğin konusunu seç.'; end if;
  select d.kod into v from oyun.by_dagilim() d where d.konu = p_konu and (p_kod is null or d.kod = p_kod) order by d.kod limit 1;
  if v is null then raise exception 'Bu konu seçilen bakanlığın görev alanında değil.'; end if;
  return v;
end $f$;

drop function if exists oyun.by_yetkili(uuid);
create or replace function oyun.by_yetkili(u uuid, p_kod text)
 returns boolean language sql stable set search_path to ''
as $f$ select u is not null and p_kod is not null and (coalesce(u = oyun.yurutme_user(), false) or oyun.bm_yetki_genis(u, p_kod) is not null) $f$;

drop function if exists oyun.by_hazir(smallint);
create or replace function oyun.by_hazir(p_il smallint, p_kod text)
 returns timestamptz language sql stable set search_path to ''
as $f$
  select max(v.karar_at + case when v.durum = 'geri' then interval '6 hours' else interval '24 hours' end)
    from oyun.belediye_yardim v where v.il_id = p_il and v.bakanlik = p_kod and v.talepli and v.durum in ('kabul', 'kismi', 'red', 'geri')
$f$;

drop function if exists oyun.by_aktar(smallint, numeric, text);
create or replace function oyun.by_aktar(p_il smallint, p_tutar numeric, p_konu text, p_kod text, p_not text)
 returns void language plpgsql set search_path to ''
as $f$
declare s jsonb := oyun.by_sinir(p_il); t timestamptz := oyun.simdi(); ilad text := (select i.ad from oyun.iller i where i.id = p_il); bk text; kn text := oyun.by_konular() ->> p_konu;
  b uuid := oyun.makam_sahibi('bel', null, p_il); once numeric; sonra numeric; net numeric;
begin
  select x.ad into bk from oyun.bakanliklar x where x.kod = p_kod and x.aktif;
  if bk is null then raise exception 'Bu bakanlık şu an kapalı.'; end if;
  if b is null then raise exception 'İlde görevde belediye başkanı yok.'; end if;
  if b = oyun.ben() then raise exception 'Kendi belediyene ödenek aktaramazsın.'; end if;
  if p_tutar is null or p_tutar < 0.001 then raise exception 'Tutar en az 1 milyon ₺ olmalı.'; end if;
  if p_tutar > (s ->> 'kalan')::numeric then
    raise exception '% Belediyesine şu an en çok % milyon ₺ aktarılabilir (haftalık yardım sınırı ve kasanın 60 günlük gelir sınırı).', ilad, oyun.bm_sayi((s ->> 'kalan')::numeric * 1000, 0);
  end if;
  perform oyun.bm_kasa_harca(p_kod, p_tutar, 'belediye_yardim', format('%s Belediyesine ödenek: %s', ilad, kn));
  select d.kasa into once from oyun.il_durum d where d.il_id = p_il for update;
  once := coalesce(once, 0);
  update oyun.il_durum set kasa = once + p_tutar where il_id = p_il returning kasa into sonra;
  -- Eylem sürerken sokak_il_gelir_kirp kasa girişini kırpar; kalan kısım tamamlanır, para kaybolmaz.
  net := sonra - once;
  if net > 0 and net < p_tutar - 0.0000001 then
    update oyun.il_durum set kasa = kasa + (p_tutar - net) * p_tutar / net where il_id = p_il;
  end if;
  insert into oyun.belediye_sehir_hareket(il_id, tur, tutar, aciklama, zaman) values (p_il, 'bakanlik_yardim', p_tutar, format('%s ödeneği: %s', bk, kn), t);
  perform oyun.bildir(b, format('%s, belediyene %s milyon ₺ aktardı (%s). Para belediye kasasında.%s', bk, oyun.bm_sayi(p_tutar * 1000, 0), kn, coalesce(' Not: ' || p_not, '')), t);
  perform oyun.olay('belediye', format('%s, %s Belediyesine %s milyon ₺ ödenek aktardı: %s.', bk, ilad, oyun.bm_sayi(p_tutar * 1000, 0), kn), p_il, null, t);
end $f$;

create or replace function public.belediye_yardim_panel()
 returns jsonb language plpgsql stable security definer set search_path to ''
as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); m oyun.makamlar; r jsonb; u oyun.ulke; iv smallint; yk text[]; vk text;
begin
  select * into u from oyun.ulke where id = 1;
  select * into m from oyun.makamlar where user_id = p.id and tur = 'bel' and bit is null order by id desc limit 1;
  iv := m.il_id;
  select array_agg(b.kod order by b.sira) into yk from oyun.bakanliklar b where b.aktif and oyun.by_yetkili(p.id, b.kod);
  vk := case when cardinality(yk) = 1 then yk[1] else oyun.by_bakanlik() end;
  r := jsonb_build_object('simdi', t, 'surum', 2, 'konular', oyun.by_konular(), 'yetkili', yk is not null,
    'bakanlik', (select jsonb_build_object('kod', b.kod, 'ad', b.ad, 'kasa', round(k.kasa, 3)) from oyun.bakanliklar b join oyun.bakanlik_kasa k on k.kod = b.kod where b.kod = vk),
    'bakanliklar', (select jsonb_agg(jsonb_build_object('kod', b.kod, 'ad', b.ad, 'kasa', round(k.kasa, 3), 'bakan', oyun.kad(oyun.makam_sahibi('bakan', b.kod, null)),
                        'yetkili', coalesce(b.kod = any(yk), false),
                        'konular', (select jsonb_agg(d.konu order by d.sira) from oyun.by_dagilim() d where d.kod = b.kod),
                        'bekliyor', iv is not null and exists (select 1 from oyun.belediye_yardim v where v.il_id = iv and v.bakanlik = b.kod and v.durum = 'bekliyor'),
                        'hazir', case when iv is not null then oyun.by_hazir(iv, b.kod) end) order by b.sira)
                      from oyun.bakanliklar b join oyun.bakanlik_kasa k on k.kod = b.kod where b.aktif),
    'pay', jsonb_build_object('oran', u.belediye_payi, 'gunluk', (oyun.ulke_hesap(u) ->> 'belediye')::numeric),
    'kilit', oyun.bel_secim_kilidi(false),
    'son', coalesce((select jsonb_agg(jsonb_build_object('id', v.id, 'il', i.ad, 'konu', v.konu, 'tutar', v.onaylanan, 'talepli', v.talepli, 'zaman', v.karar_at,
                        'bakanlik', b.ad, 'veren', oyun.kad(v.karar_veren)) order by v.karar_at desc)
                       from (select * from oyun.belediye_yardim where onaylanan is not null order by karar_at desc limit 20) v
                       join oyun.iller i on i.id = v.il_id left join oyun.bakanliklar b on b.kod = v.bakanlik), '[]'::jsonb));
  if iv is not null then
    r := r || jsonb_build_object('baskan', oyun.by_sinir(iv) || jsonb_build_object('il_id', iv, 'il', (select i.ad from oyun.iller i where i.id = iv),
      'pay_gunluk', (select round(oyun.il_gunluk_gelir(i.mv) * 0.5 * u.belediye_payi / 10 * u.endeks, 4) from oyun.iller i where i.id = iv),
      'talepler', coalesce((select jsonb_agg(jsonb_build_object('id', v.id, 'konu', v.konu, 'bakanlik', b.ad, 'tutar', v.tutar, 'gerekce', v.gerekce, 'durum', v.durum, 'talepli', v.talepli,
                        'olusturma', v.olusturma, 'son', v.son, 'onaylanan', v.onaylanan, 'karar_notu', v.karar_notu) order by (v.durum = 'bekliyor') desc, v.id desc)
                       from (select * from oyun.belediye_yardim where il_id = iv order by id desc limit 15) v left join oyun.bakanliklar b on b.kod = v.bakanlik), '[]'::jsonb)));
  end if;
  if yk is not null then
    r := r || jsonb_build_object(
      'bekleyen', coalesce((select jsonb_agg(jsonb_build_object('id', v.id, 'il', i.ad, 'baskan', oyun.kad(v.baskan), 'konu', v.konu, 'tutar', v.tutar, 'gerekce', v.gerekce,
                        'bakanlik_kod', v.bakanlik, 'son', v.son, 'sinir', oyun.by_sinir(v.il_id)) order by v.son)
                       from (select * from oyun.belediye_yardim z where z.durum = 'bekliyor' and z.son > t and z.bakanlik = any(yk) order by z.son limit 80) v
                       join oyun.iller i on i.id = v.il_id), '[]'::jsonb),
      'iller', coalesce((select jsonb_agg(jsonb_build_object('il_id', x.il_id, 'il', x.ad, 'baskan', oyun.kad(x.user_id)) || x.s
                         order by (x.s ->> 'kasa')::numeric / greatest((x.s ->> 'gunluk_gelir')::numeric, 0.0001))
                       from (select k.il_id, i.ad, k.user_id, oyun.by_sinir(k.il_id) s from oyun.makamlar k join oyun.iller i on i.id = k.il_id
                              where k.tur = 'bel' and k.bit is null) x), '[]'::jsonb));
  end if;
  return r;
end $f$;

drop function if exists public.belediye_yardim_iste(text, numeric, text);
create or replace function public.belediye_yardim_iste(p_konu text, p_tutar numeric, p_gerekce text, p_bakanlik text default null)
 returns jsonb language plpgsql security definer set search_path to ''
as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); m oyun.makamlar := oyun.baskan_zorunlu(p); v_kod text := oyun.by_coz(p_bakanlik, p_konu);
  s jsonb; g text; tut numeric := round(coalesce(p_tutar, 0), 3); hz timestamptz; kilit text := oyun.bel_secim_kilidi(false); h uuid;
begin
  if kilit is not null then raise exception '%', kilit; end if;
  g := oyun.metin_temizle(oyun.bm_metin(p_gerekce, 'Gerekçe', 30, 1000), 1000);
  perform pg_advisory_xact_lock(hashtext('belediye_yardim'), m.il_id);
  if exists (select 1 from oyun.belediye_yardim where il_id = m.il_id and bakanlik = v_kod and durum = 'bekliyor') then raise exception 'Bu bakanlıkta karar bekleyen bir başvurun var.'; end if;
  if (select count(*) from oyun.belediye_yardim where il_id = m.il_id and durum = 'bekliyor') >= 3 then raise exception 'Aynı anda en çok 3 bakanlıkta bekleyen başvurun olabilir.'; end if;
  hz := oyun.by_hazir(m.il_id, v_kod);
  if hz > t then raise exception 'Bu bakanlığa yeni başvuru % tarihinden sonra yapılabilir.', to_char(hz at time zone 'Europe/Istanbul', 'DD.MM HH24:MI'); end if;
  s := oyun.by_sinir(m.il_id);
  if (s ->> 'kalan')::numeric < 0.001 then raise exception 'Belediyen şu an ödenek alamaz: haftalık yardım sınırı doldu ya da kasada 60 günlük gelirden fazla para var.'; end if;
  if tut < 0.001 or tut > (s ->> 'kalan')::numeric then
    raise exception 'Tutar 1 ile % milyon ₺ arasında olmalı.', oyun.bm_sayi((s ->> 'kalan')::numeric * 1000, 0);
  end if;
  insert into oyun.belediye_yardim(il_id, bakanlik, baskan, konu, tutar, gerekce, olusturma, son)
  values (m.il_id, v_kod, p.id, p_konu, tut, g, t, t + interval '96 hours');
  h := coalesce(oyun.makam_sahibi('bakan', v_kod, null), oyun.yurutme_user());
  if h is not null and h <> p.id then
    perform oyun.bildir(h, format('%s Belediyesi, %s ödeneğinden %s milyon ₺ istedi (%s). Karar yeri: Bakanlık masası › Belediyelere yardım.',
      (select i.ad from oyun.iller i where i.id = m.il_id), (select b.ad from oyun.bakanliklar b where b.kod = v_kod), oyun.bm_sayi(tut * 1000, 0), oyun.by_konular() ->> p_konu), t);
  end if;
  return public.belediye_yardim_panel();
end $f$;

create or replace function public.belediye_yardim_karar(p_id bigint, p_kabul boolean, p_tutar numeric default null, p_not text default null)
 returns jsonb language plpgsql security definer set search_path to ''
as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); v oyun.belediye_yardim; tut numeric; nt text; b uuid; kilit text := oyun.bel_secim_kilidi(false);
begin
  select * into v from oyun.belediye_yardim where id = p_id;
  if v.id is null then raise exception 'Başvuru bulunamadı.'; end if;
  if not oyun.by_yetkili(p.id, v.bakanlik) then raise exception 'Bu başvuruya ilgili bakan ya da Cumhurbaşkanı karar verir.'; end if;
  perform pg_advisory_xact_lock(hashtext('belediye_yardim'), v.il_id);
  select * into v from oyun.belediye_yardim where id = p_id for update;
  if v.durum <> 'bekliyor' then raise exception 'Bu başvuru zaten sonuçlandı.'; end if;
  if v.son <= t then raise exception 'Başvurunun süresi dolmuş.'; end if;
  nt := oyun.not_temizle(p_not, 400);
  if nt is not null then nt := oyun.bm_metin(nt, 'Not', 2, 400); end if;
  if not coalesce(p_kabul, false) then
    b := oyun.makam_sahibi('bel', null, v.il_id);
    update oyun.belediye_yardim set durum = 'red', karar_veren = p.id, karar_at = t, karar_notu = nt where id = v.id;
    if b is not null then perform oyun.bildir(b, format('%s, belediyenin %s milyon ₺ ödenek başvurusunu reddetti%s',
      (select x.ad from oyun.bakanliklar x where x.kod = v.bakanlik), oyun.bm_sayi(v.tutar * 1000, 0), coalesce(': ' || nt, '.')), t); end if;
    return public.belediye_yardim_panel();
  end if;
  if kilit is not null then raise exception '%', kilit; end if;
  tut := round(coalesce(p_tutar, v.tutar), 3);
  if tut <= 0 or tut > v.tutar then raise exception 'Onaylanan tutar istenen tutardan (% milyon ₺) fazla olamaz.', oyun.bm_sayi(v.tutar * 1000, 0); end if;
  perform oyun.by_aktar(v.il_id, tut, v.konu, v.bakanlik, nt);
  update oyun.belediye_yardim set durum = case when tut < v.tutar then 'kismi' else 'kabul' end, karar_veren = p.id, karar_at = t, karar_notu = nt, onaylanan = tut where id = v.id;
  return public.belediye_yardim_panel();
end $f$;

drop function if exists public.belediye_yardim_gonder(integer, text, numeric, text);
create or replace function public.belediye_yardim_gonder(p_il integer, p_konu text, p_tutar numeric, p_not text default null, p_bakanlik text default null)
 returns jsonb language plpgsql security definer set search_path to ''
as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); tut numeric := round(coalesce(p_tutar, 0), 3); nt text; kilit text := oyun.bel_secim_kilidi(false); il smallint; v_kod text := oyun.by_coz(p_bakanlik, p_konu);
begin
  if not oyun.by_yetkili(p.id, v_kod) then raise exception 'Bu ödeneği ilgili bakan ya da Cumhurbaşkanı gönderir.'; end if;
  if kilit is not null then raise exception '%', kilit; end if;
  select i.id into il from oyun.iller i where i.id = p_il;
  if il is null then raise exception 'İl bulunamadı.'; end if;
  perform pg_advisory_xact_lock(hashtext('belediye_yardim'), il);
  nt := oyun.not_temizle(p_not, 400);
  if nt is not null then nt := oyun.bm_metin(nt, 'Not', 2, 400); end if;
  perform oyun.by_aktar(il, tut, p_konu, v_kod, nt);
  insert into oyun.belediye_yardim(il_id, bakanlik, baskan, talepli, konu, tutar, durum, olusturma, karar_veren, karar_at, karar_notu, onaylanan)
  values (il, v_kod, oyun.makam_sahibi('bel', null, il), false, p_konu, tut, 'kabul', t, p.id, t, nt, tut);
  return public.belediye_yardim_panel();
end $f$;

do $yetki$
declare r record;
begin
  for r in select p.oid::regprocedure fn, n.nspname s from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where (n.nspname = 'oyun' and p.proname in ('by_konu_liste', 'by_konular', 'by_dagilim', 'by_coz', 'by_yetkili', 'by_hazir', 'by_aktar'))
        or (n.nspname = 'public' and p.proname in ('belediye_yardim_panel', 'belediye_yardim_iste', 'belediye_yardim_karar', 'belediye_yardim_gonder')) loop
    execute format('revoke all on function %s from public, anon, authenticated', r.fn);
    if r.s = 'public' then execute format('grant execute on function %s to authenticated, service_role', r.fn); end if;
  end loop;
end $yetki$;
