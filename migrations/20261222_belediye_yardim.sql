-- =====================================================================
--  22.12.2026 · BELEDİYELERE BÜTÇE AKTARIMI (Ercan: "Oyunda belediyelere bütçe aktarma yok mu, yoksa eklensin;
--  gerçekte nasıl kim tarafından aktarılıyorsa öyle yapılsın")
--  Gerçekteki iki yol:
--   1) Genel bütçe vergi payı (5779 sayılı Kanun): Hazine'den, İller Bankası eliyle, kendiliğinden. Oyunda ZATEN VAR
--      (gunluk_ekonomi 'belediye_payi' + belediye_gunluk); oranı Meclis değiştirir. Burada yalnız ekranda gösterilir.
--   2) Bakanlık yardımı: belediye başkanı gerekçeyle başvurur, şehircilikten sorumlu bakanlık kendi kasasından aktarır. YENİ.
--  Bakanlık: adında Çevre/Şehircilik geçen ya da alanı 'cevre' olan açık bakanlık; yoksa Hazine ve Maliye.
--  Karar: bakan, yetki devredilmiş bakan yardımcısı ya da Cumhurbaşkanı. 48 saat karar çıkmazsa CB'ye hatırlatılır, 96 saatte düşer.
--  Sınır: belediye başına 7 günde en çok 10 günlük gelir (en az 0,25, en çok 3 milyar ₺); kasa 60 günlük geliri aşamaz.
-- =====================================================================
create table if not exists oyun.belediye_yardim (
  id bigint generated always as identity primary key,
  il_id smallint not null references oyun.iller(id),
  bakanlik text not null,
  baskan uuid not null references oyun.profiller(id) on delete cascade,
  talepli boolean not null default true,
  konu text not null,
  tutar numeric not null check (tutar > 0),
  gerekce text,
  durum text not null default 'bekliyor' check (durum in ('bekliyor', 'kabul', 'kismi', 'red', 'geri', 'dustu')),
  olusturma timestamptz not null,
  son timestamptz,
  cb_uyari timestamptz,
  karar_veren uuid references oyun.profiller(id) on delete set null,
  karar_at timestamptz,
  karar_notu text,
  onaylanan numeric
);
create unique index if not exists belediye_yardim_tek_bekleyen on oyun.belediye_yardim (il_id) where durum = 'bekliyor';
create index if not exists belediye_yardim_il on oyun.belediye_yardim (il_id, id desc);
create index if not exists belediye_yardim_karar on oyun.belediye_yardim (karar_at desc) where onaylanan is not null;
create index if not exists belediye_yardim_baskan on oyun.belediye_yardim (baskan);
create index if not exists belediye_yardim_karar_veren on oyun.belediye_yardim (karar_veren);
alter table oyun.belediye_yardim enable row level security;

create or replace function oyun.by_konular()
 returns jsonb language sql immutable set search_path to ''
as $f$ select '{"altyapi":"Su, kanalizasyon ve altyapı","ulasim":"Yol ve toplu ulaşım","afet":"Afet hazırlığı ve onarım","donusum":"Kentsel dönüşüm ve yapı güvenliği","cevre":"Çevre, atık ve yeşil alan","sosyal":"Sosyal yardım ve hizmetler","butce":"Personel, borç ve zorunlu giderler"}'::jsonb $f$;

create or replace function oyun.by_bakanlik()
 returns text language sql stable set search_path to ''
as $f$
  select b.kod from oyun.bakanliklar b
   where b.aktif and (b.alan = 'cevre' or b.ad ~ '(Çevre|Şehircilik)' or b.kod = 'maliye')
   order by (b.kod = 'maliye'), (b.ad ~ 'Şehircilik') desc, b.sira limit 1
$f$;

create or replace function oyun.by_yetkili(u uuid)
 returns boolean language sql stable set search_path to ''
as $f$ select u is not null and (coalesce(u = oyun.yurutme_user(), false) or oyun.bm_yetki_genis(u, oyun.by_bakanlik()) is not null) $f$;

create or replace function oyun.by_sinir(p_il smallint)
 returns jsonb language sql stable set search_path to ''
as $f$
  with a as materialized (select oyun.il_gelir(p_il) g, (select coalesce(d.kasa, 0) from oyun.il_durum d where d.il_id = p_il) kasa,
                    (select coalesce(sum(y.onaylanan), 0) from oyun.belediye_yardim y
                      where y.il_id = p_il and y.onaylanan is not null and y.karar_at > oyun.simdi() - interval '7 days') alinan),
       b as (select *, round(least(3, greatest(0.25, 10 * g)), 3) haftalik, round(60 * g, 3) kasa_tavan from a)
  select jsonb_build_object('kasa', round(kasa, 4), 'gunluk_gelir', g, 'haftalik', haftalik, 'alinan', round(alinan, 3), 'kasa_tavan', kasa_tavan,
    'kalan', greatest(0, floor(least(haftalik - alinan, kasa_tavan - kasa) * 1000) / 1000)) from b
$f$;

-- Yeni başvuru ne zaman yapılabilir: karardan 24 saat, geri çekmeden 6 saat sonra.
create or replace function oyun.by_hazir(p_il smallint)
 returns timestamptz language sql stable set search_path to ''
as $f$
  select max(v.karar_at + case when v.durum = 'geri' then interval '6 hours' else interval '24 hours' end)
    from oyun.belediye_yardim v where v.il_id = p_il and v.talepli and v.durum in ('kabul', 'kismi', 'red', 'geri')
$f$;

-- Parayı bakanlık kasasından belediye kasasına geçirir. Çağıran, il kilidini almış ve yetkiyi doğrulamış olmalı.
create or replace function oyun.by_aktar(p_il smallint, p_tutar numeric, p_konu text)
 returns void language plpgsql set search_path to ''
as $f$
declare s jsonb := oyun.by_sinir(p_il); v_kod text := oyun.by_bakanlik(); ilad text := (select i.ad from oyun.iller i where i.id = p_il); once numeric; sonra numeric; net numeric;
begin
  if p_tutar is null or p_tutar < 0.001 then raise exception 'Tutar en az 1 milyon ₺ olmalı.'; end if;
  if p_tutar > (s ->> 'kalan')::numeric then
    raise exception '% Belediyesine şu an en çok % milyon ₺ aktarılabilir (haftalık yardım sınırı ve kasanın 60 günlük gelir sınırı).', ilad, oyun.bm_sayi((s ->> 'kalan')::numeric * 1000, 0);
  end if;
  perform oyun.bm_kasa_harca(v_kod, p_tutar, 'belediye_yardim', format('%s Belediyesine yardım: %s', ilad, oyun.by_konular() ->> p_konu));
  select d.kasa into once from oyun.il_durum d where d.il_id = p_il for update;
  once := coalesce(once, 0);
  update oyun.il_durum set kasa = once + p_tutar where il_id = p_il returning kasa into sonra;
  -- Eylem sürerken sokak_il_gelir_kirp kasa girişini kırpar; o kural vergi içindir. Kalan kısım tamamlanır, para kaybolmaz.
  net := sonra - once;
  if net > 0 and net < p_tutar - 0.0000001 then
    update oyun.il_durum set kasa = kasa + (p_tutar - net) * p_tutar / net where il_id = p_il;
  end if;
  insert into oyun.belediye_sehir_hareket(il_id, tur, tutar, aciklama, zaman)
  values (p_il, 'bakanlik_yardim', p_tutar, format('%s yardımı: %s', (select b.ad from oyun.bakanliklar b where b.kod = v_kod), oyun.by_konular() ->> p_konu), oyun.simdi());
end $f$;

create or replace function public.belediye_yardim_panel()
 returns jsonb language plpgsql stable security definer set search_path to ''
as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); v_kod text := oyun.by_bakanlik(); y boolean; m oyun.makamlar; r jsonb; u oyun.ulke; iv smallint;
begin
  y := oyun.by_yetkili(p.id);
  select * into u from oyun.ulke where id = 1;
  select * into m from oyun.makamlar where user_id = p.id and tur = 'bel' and bit is null order by id desc limit 1;
  r := jsonb_build_object('simdi', t, 'konular', oyun.by_konular(), 'yetkili', y,
    'bakanlik', (select jsonb_build_object('kod', b.kod, 'ad', b.ad, 'kasa', round(k.kasa, 3), 'bakan', oyun.kad(oyun.makam_sahibi('bakan', b.kod, null)))
                   from oyun.bakanliklar b join oyun.bakanlik_kasa k on k.kod = b.kod where b.kod = v_kod),
    'pay', jsonb_build_object('oran', u.belediye_payi, 'gunluk', (oyun.ulke_hesap(u) ->> 'belediye')::numeric),
    'kilit', oyun.bel_secim_kilidi(false),
    'son', coalesce((select jsonb_agg(jsonb_build_object('id', v.id, 'il', i.ad, 'konu', v.konu, 'tutar', v.onaylanan, 'talepli', v.talepli, 'zaman', v.karar_at,
                        'veren', oyun.kad(v.karar_veren)) order by v.karar_at desc)
                       from (select * from oyun.belediye_yardim where onaylanan is not null order by karar_at desc limit 15) v join oyun.iller i on i.id = v.il_id), '[]'::jsonb));
  if m.id is not null then
    iv := m.il_id;
    r := r || jsonb_build_object('baskan', oyun.by_sinir(iv) || jsonb_build_object('il_id', iv, 'il', (select i.ad from oyun.iller i where i.id = iv),
      'pay_gunluk', (select round(oyun.il_gunluk_gelir(i.mv) * 0.5 * u.belediye_payi / 10 * u.endeks, 4) from oyun.iller i where i.id = iv),
      'hazir', oyun.by_hazir(iv),
      'talepler', coalesce((select jsonb_agg(jsonb_build_object('id', v.id, 'konu', v.konu, 'tutar', v.tutar, 'gerekce', v.gerekce, 'durum', v.durum, 'talepli', v.talepli,
                        'olusturma', v.olusturma, 'son', v.son, 'onaylanan', v.onaylanan, 'karar_notu', v.karar_notu) order by v.id desc)
                       from (select * from oyun.belediye_yardim where il_id = iv order by id desc limit 10) v), '[]'::jsonb)));
  end if;
  if y then
    r := r || jsonb_build_object(
      'bekleyen', coalesce((select jsonb_agg(jsonb_build_object('id', v.id, 'il', i.ad, 'baskan', oyun.kad(v.baskan), 'konu', v.konu, 'tutar', v.tutar, 'gerekce', v.gerekce,
                        'son', v.son, 'sinir', oyun.by_sinir(v.il_id)) order by v.son)
                       from oyun.belediye_yardim v join oyun.iller i on i.id = v.il_id where v.durum = 'bekliyor' and v.son > t), '[]'::jsonb),
      'iller', coalesce((select jsonb_agg(jsonb_build_object('il_id', x.il_id, 'il', x.ad, 'baskan', oyun.kad(x.user_id)) || x.s
                         order by (x.s ->> 'kasa')::numeric / greatest((x.s ->> 'gunluk_gelir')::numeric, 0.0001))
                       from (select k.il_id, i.ad, k.user_id, oyun.by_sinir(k.il_id) s from oyun.makamlar k join oyun.iller i on i.id = k.il_id
                              where k.tur = 'bel' and k.bit is null) x), '[]'::jsonb));
  end if;
  return r;
end $f$;

create or replace function public.belediye_yardim_iste(p_konu text, p_tutar numeric, p_gerekce text)
 returns jsonb language plpgsql security definer set search_path to ''
as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); m oyun.makamlar := oyun.baskan_zorunlu(p); v_kod text := oyun.by_bakanlik();
  s jsonb; g text; tut numeric := round(coalesce(p_tutar, 0), 3); ilad text; hz timestamptz; kilit text := oyun.bel_secim_kilidi(false); h uuid;
begin
  if kilit is not null then raise exception '%', kilit; end if;
  if v_kod is null then raise exception 'Belediye yardımlarından sorumlu açık bir bakanlık yok.'; end if;
  if p_konu is null or not oyun.by_konular() ? p_konu then raise exception 'Yardımın ne için istendiğini seç.'; end if;
  g := oyun.metin_temizle(oyun.bm_metin(p_gerekce, 'Gerekçe', 30, 1000), 1000);
  perform pg_advisory_xact_lock(hashtext('belediye_yardim'), m.il_id);
  if exists (select 1 from oyun.belediye_yardim where il_id = m.il_id and durum = 'bekliyor') then raise exception 'Belediyenin karar bekleyen bir başvurusu var.'; end if;
  hz := oyun.by_hazir(m.il_id);
  if hz > t then raise exception 'Yeni başvuru % tarihinden sonra yapılabilir.', to_char(hz at time zone 'Europe/Istanbul', 'DD.MM HH24:MI'); end if;
  s := oyun.by_sinir(m.il_id);
  if (s ->> 'kalan')::numeric < 0.001 then raise exception 'Belediyen şu an yardım alamaz: haftalık yardım sınırı doldu ya da kasada 60 günlük gelirden fazla para var.'; end if;
  if tut < 0.001 or tut > (s ->> 'kalan')::numeric then
    raise exception 'Tutar 1 ile % milyon ₺ arasında olmalı.', oyun.bm_sayi((s ->> 'kalan')::numeric * 1000, 0);
  end if;
  insert into oyun.belediye_yardim(il_id, bakanlik, baskan, konu, tutar, gerekce, olusturma, son)
  values (m.il_id, v_kod, p.id, p_konu, tut, g, t, t + interval '96 hours');
  select ad into ilad from oyun.iller where id = m.il_id;
  h := coalesce(oyun.makam_sahibi('bakan', v_kod, null), oyun.yurutme_user());
  if h is not null and h <> p.id then
    perform oyun.bildir(h, format('%s Belediyesi bakanlıktan %s milyon ₺ yardım istedi (%s). Karar yeri: Bakanlık masası › Belediyelere yardım.',
      ilad, oyun.bm_sayi(tut * 1000, 0), oyun.by_konular() ->> p_konu), t);
  end if;
  return public.belediye_yardim_panel();
end $f$;

create or replace function public.belediye_yardim_geri_cek(p_id bigint)
 returns jsonb language plpgsql security definer set search_path to ''
as $f$
declare p oyun.profiller := oyun.profilim(); m oyun.makamlar := oyun.baskan_zorunlu(p);
begin
  update oyun.belediye_yardim set durum = 'geri', karar_at = oyun.simdi() where id = p_id and il_id = m.il_id and durum = 'bekliyor';
  if not found then raise exception 'Geri çekilecek bekleyen başvuru yok.'; end if;
  return public.belediye_yardim_panel();
end $f$;

create or replace function public.belediye_yardim_karar(p_id bigint, p_kabul boolean, p_tutar numeric default null, p_not text default null)
 returns jsonb language plpgsql security definer set search_path to ''
as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); v oyun.belediye_yardim; tut numeric; nt text; ilad text; b uuid; kilit text := oyun.bel_secim_kilidi(false); bk text;
begin
  if not oyun.by_yetkili(p.id) then raise exception 'Belediye yardımlarına sorumlu bakan ya da Cumhurbaşkanı karar verir.'; end if;
  select * into v from oyun.belediye_yardim where id = p_id;
  if v.id is null then raise exception 'Başvuru bulunamadı.'; end if;
  perform pg_advisory_xact_lock(hashtext('belediye_yardim'), v.il_id);
  select * into v from oyun.belediye_yardim where id = p_id for update;
  if v.durum <> 'bekliyor' then raise exception 'Bu başvuru zaten sonuçlandı.'; end if;
  if v.son <= t then raise exception 'Başvurunun süresi dolmuş.'; end if;
  nt := oyun.not_temizle(p_not, 400);
  if nt is not null then nt := oyun.bm_metin(nt, 'Not', 2, 400); end if;
  select ad into ilad from oyun.iller where id = v.il_id;
  b := oyun.makam_sahibi('bel', null, v.il_id);
  if not coalesce(p_kabul, false) then
    update oyun.belediye_yardim set durum = 'red', karar_veren = p.id, karar_at = t, karar_notu = nt where id = v.id;
    if b is not null then perform oyun.bildir(b, format('Belediyenin %s milyon ₺ yardım başvurusu reddedildi%s', oyun.bm_sayi(v.tutar * 1000, 0), coalesce(': ' || nt, '.')), t); end if;
    return public.belediye_yardim_panel();
  end if;
  if kilit is not null then raise exception '%', kilit; end if;
  if b is null then raise exception 'İlde görevde belediye başkanı yok; başvuru onaylanamaz.'; end if;
  if b = p.id then raise exception 'Kendi belediyenin başvurusuna karar veremezsin.'; end if;
  tut := round(coalesce(p_tutar, v.tutar), 3);
  if tut <= 0 or tut > v.tutar then raise exception 'Onaylanan tutar istenen tutardan (% milyon ₺) fazla olamaz.', oyun.bm_sayi(v.tutar * 1000, 0); end if;
  perform oyun.by_aktar(v.il_id, tut, v.konu);
  update oyun.belediye_yardim set durum = case when tut < v.tutar then 'kismi' else 'kabul' end, karar_veren = p.id, karar_at = t, karar_notu = nt, onaylanan = tut, bakanlik = oyun.by_bakanlik() where id = v.id;
  select ad into bk from oyun.bakanliklar where kod = oyun.by_bakanlik();
  perform oyun.bildir(b, format('%s, belediyene %s milyon ₺ aktardı (%s). Para belediye kasasında.%s', bk, oyun.bm_sayi(tut * 1000, 0), oyun.by_konular() ->> v.konu, coalesce(' Not: ' || nt, '')), t);
  perform oyun.olay('belediye', format('%s, %s Belediyesine %s milyon ₺ yardım aktardı: %s.', bk, ilad, oyun.bm_sayi(tut * 1000, 0), oyun.by_konular() ->> v.konu), v.il_id, null, t);
  return public.belediye_yardim_panel();
end $f$;

create or replace function public.belediye_yardim_gonder(p_il integer, p_konu text, p_tutar numeric, p_not text default null)
 returns jsonb language plpgsql security definer set search_path to ''
as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); tut numeric := round(coalesce(p_tutar, 0), 3); nt text; ilad text; b uuid; kilit text := oyun.bel_secim_kilidi(false); bk text; il smallint;
begin
  if not oyun.by_yetkili(p.id) then raise exception 'Belediyelere yardımı sorumlu bakan ya da Cumhurbaşkanı gönderir.'; end if;
  if kilit is not null then raise exception '%', kilit; end if;
  if p_konu is null or not oyun.by_konular() ? p_konu then raise exception 'Yardımın konusunu seç.'; end if;
  select id, ad into il, ilad from oyun.iller where id = p_il;
  if il is null then raise exception 'İl bulunamadı.'; end if;
  perform pg_advisory_xact_lock(hashtext('belediye_yardim'), il);
  b := oyun.makam_sahibi('bel', null, il);
  if b is null then raise exception 'İlde görevde belediye başkanı yok.'; end if;
  if b = p.id then raise exception 'Kendi belediyene yardım gönderemezsin.'; end if;
  nt := oyun.not_temizle(p_not, 400);
  if nt is not null then nt := oyun.bm_metin(nt, 'Not', 2, 400); end if;
  perform oyun.by_aktar(il, tut, p_konu);
  insert into oyun.belediye_yardim(il_id, bakanlik, baskan, talepli, konu, tutar, durum, olusturma, karar_veren, karar_at, karar_notu, onaylanan)
  values (il, oyun.by_bakanlik(), b, false, p_konu, tut, 'kabul', t, p.id, t, nt, tut);
  select ad into bk from oyun.bakanliklar where kod = oyun.by_bakanlik();
  perform oyun.bildir(b, format('%s, belediyene %s milyon ₺ aktardı (%s). Para belediye kasasında.%s', bk, oyun.bm_sayi(tut * 1000, 0), oyun.by_konular() ->> p_konu, coalesce(' Not: ' || nt, '')), t);
  perform oyun.olay('belediye', format('%s, %s Belediyesine %s milyon ₺ yardım aktardı: %s.', bk, ilad, oyun.bm_sayi(tut * 1000, 0), oyun.by_konular() ->> p_konu), il, null, t);
  return public.belediye_yardim_panel();
end $f$;

create or replace function oyun.by_tick()
 returns void language plpgsql security definer set search_path to ''
as $f$
declare r record; t timestamptz := oyun.simdi(); cb uuid := oyun.yurutme_user();
begin
  for r in select v.id, v.baskan, v.tutar from oyun.belediye_yardim v where v.durum = 'bekliyor' and v.son <= t order by v.id limit 100 for update skip locked loop
    update oyun.belediye_yardim set durum = 'dustu', karar_at = t where id = r.id;
    perform oyun.bildir(r.baskan, format('Belediyenin %s milyon ₺ yardım başvurusu 96 saatte karara bağlanmadığı için düştü. Hemen yeniden başvurabilirsin.', oyun.bm_sayi(r.tutar * 1000, 0)), t);
  end loop;
  if cb is null then return; end if;
  for r in update oyun.belediye_yardim v set cb_uyari = t where v.durum = 'bekliyor' and v.cb_uyari is null and v.olusturma <= t - interval '48 hours' returning v.id loop
    null;
  end loop;
  if found then
    perform oyun.bildir(cb, 'Belediyelerin yardım başvuruları 48 saattir karar bekliyor. Bakan karar vermezse sen de verebilirsin: Bakanlık masası › Belediyelere yardım.', t);
  end if;
end $f$;

create or replace function oyun.bk_tur_ad(p_tur text)
 returns text language sql immutable set search_path to ''
as $f$
  select case p_tur when 'program' then 'Resmî programlar' when 'emir' then 'İl güvenlik emirleri' when 'hukuk' then 'Avukat giderleri'
    when 'yonetim' then 'Oyun yönetimi' when 'belediye_yardim' then 'Belediyelere yardım' else p_tur end
$f$;

insert into oyun.zamanlayici_adim (adim, komut, periyot_dk, ofset_dk, sira)
values ('belediye_yardim', 'select oyun.by_tick()', 30, 11, 140) on conflict (adim) do nothing;

do $yetki$
declare r record;
begin
  for r in select p.oid::regprocedure fn, n.nspname s from pg_proc p join pg_namespace n on n.oid = p.pronamespace
     where (n.nspname = 'oyun' and p.proname in ('by_konular', 'by_bakanlik', 'by_yetkili', 'by_sinir', 'by_hazir', 'by_aktar', 'by_tick', 'bk_tur_ad'))
        or (n.nspname = 'public' and p.proname in ('belediye_yardim_panel', 'belediye_yardim_iste', 'belediye_yardim_geri_cek', 'belediye_yardim_karar', 'belediye_yardim_gonder')) loop
    execute format('revoke all on function %s from public, anon, authenticated', r.fn);
    if r.s = 'public' then execute format('grant execute on function %s to authenticated, service_role', r.fn); end if;
  end loop;
  if to_regclass('oyun.kalkan2_okuma') is not null then
    insert into oyun.kalkan2_okuma (ad, kaynak) values ('belediye_yardim_panel', 'elle') on conflict (ad) do nothing;
  end if;
end $yetki$;
