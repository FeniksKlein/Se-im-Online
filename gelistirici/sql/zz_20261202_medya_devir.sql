-- 02.12.2026 · MEDYA DEVRİ (kişiye devir teklifi: medya_devir_*). Canlıda 2.12.2026'da kurulmuştu, depoya 23.12.2026'da alındı (zz_20261223_gazete_ilan.sql buna dayanır).
-- medya_devir_20261202
alter table oyun.ticaret_devir_kayit drop constraint if exists ticaret_devir_kayit_tur_check;
alter table oyun.ticaret_devir_kayit add constraint ticaret_devir_kayit_tur_check
  check (tur = any (array['mulk_devlet','sirket_tam','sirket_hisse','medya_tv','medya_gazete','medya_dergi']));

create table if not exists oyun.medya_devir (
  id bigserial primary key,
  tur text not null check (tur in ('tv','gazete','dergi')),
  kurum_id bigint not null,
  ad text not null,
  satici uuid not null references oyun.profiller(id),
  alici uuid not null references oyun.profiller(id),
  bedel numeric not null check (bedel >= 10000 and bedel <= 1000000000 and bedel = round(bedel)),
  kasa_anlik numeric not null default 0,
  durum text not null default 'bekliyor' check (durum in ('bekliyor','kabul','red','iptal','gecersiz','suresi_doldu')),
  olusturma timestamptz not null,
  bitis timestamptz not null,
  sonuc timestamptz,
  sonuc_not text
);
create unique index if not exists medya_devir_tek_bekleyen on oyun.medya_devir(tur, kurum_id) where durum = 'bekliyor';
create index if not exists medya_devir_alici on oyun.medya_devir(alici, durum);
create index if not exists medya_devir_satici on oyun.medya_devir(satici, durum);
alter table oyun.medya_devir enable row level security;

create or replace function oyun.medya_tur_ad(p_tur text) returns text language sql immutable set search_path to '' as $f$
  select case p_tur when 'tv' then 'TV kanalı' when 'gazete' then 'Gazete' when 'dergi' then 'Karikatür dergisi' else p_tur end
$f$;

create or replace function oyun.medya_kurum(p_tur text, p_id bigint, out sahip uuid, out aktif boolean, out ad text, out kasa numeric)
language plpgsql stable set search_path to '' as $f$
begin
  if p_tur = 'tv' then select k.sahip, k.aktif, k.ad, k.kasa into sahip, aktif, ad, kasa from oyun.tv_kanal k where k.id = p_id;
  elsif p_tur = 'gazete' then select g.sahip, g.aktif, g.ad, g.kasa into sahip, aktif, ad, kasa from oyun.oyuncu_gazeteleri g where g.id = p_id;
  elsif p_tur = 'dergi' then select d.sahip, d.aktif, d.ad, d.kasa into sahip, aktif, ad, kasa from oyun.karikatur_dergi d where d.id = p_id;
  end if;
  kasa := coalesce(kasa, 0);
end $f$;

create or replace function oyun.medya_devir_engel(p_tur text, p_id bigint, p_satici uuid, p_alici uuid)
returns text language plpgsql stable set search_path to '' as $f$
declare k record; t timestamptz := oyun.simdi();
begin
  select * into k from oyun.medya_kurum(p_tur, p_id);
  if k.sahip is null then return 'Kurum bulunamadı.'; end if;
  if k.sahip is distinct from p_satici then return 'Satıcı artık bu kurumun sahibi değil.'; end if;
  if not coalesce(k.aktif, false) then return 'Kurum faal değil (kapatılmış).'; end if;
  if exists (select 1 from oyun.profiller p where p.id = p_satici and p.yasakli) then return 'Satıcının hesabı şu an işlem yapamıyor.'; end if;
  if p_alici is not null then
    if p_alici = p_satici then return 'Kendine devir yapamazsın.'; end if;
    if not exists (select 1 from oyun.profiller p where p.id = p_alici and not p.yasakli) then return 'Alıcının hesabı şu an işlem yapamıyor.'; end if;
    if p_tur = 'tv' and exists (select 1 from oyun.tv_kanal x where x.sahip = p_alici and x.aktif) then return 'Alıcının zaten bir TV kanalı var. Bir oyuncu en fazla bir TV kanalına sahip olabilir.'; end if;
    if p_tur = 'gazete' and exists (select 1 from oyun.oyuncu_gazeteleri x where x.sahip = p_alici and x.aktif) then return 'Alıcının zaten bir gazetesi var. Bir oyuncu en fazla bir gazeteye sahip olabilir.'; end if;
    if p_tur = 'dergi' and exists (select 1 from oyun.karikatur_dergi x where x.sahip = p_alici and x.aktif) then return 'Alıcının zaten bir karikatür dergisi var. Bir oyuncu en fazla bir dergiye sahip olabilir.'; end if;
    if oyun.iliskili(p_satici, p_alici) then return 'Aynı cihazdan ya da bağlantılı hesaplar arasında devir yapılamaz.'; end if;
  end if;
  if p_tur = 'tv' and exists (select 1 from oyun.tv_program pr where pr.kanal_id = p_id and pr.durum = 'planli'
                               and pr.gercek_bas is not null and pr.gercek_bit is null) then
    return 'Kanalda canlı yayın sürüyor. Yayın bitince devredebilirsin.'; end if;
  if p_tur = 'gazete' and k.kasa > 0 and exists (select 1 from oyun.parti_kurum_bagis_guvenlik b where b.hedef_tur = 'gazete' and b.hedef_id = p_id
             and p_satici in (b.islemi_yapan, b.genel_baskan)) then
    return 'Bu gazeteye parti bağışı yönlendirildi ve kasasında para var; bu durumda gazete satılamaz.'; end if;
  return null;
end $f$;

create or replace function oyun.medya_devir_sure_tick() returns void language sql security definer set search_path to '' as $f$
  update oyun.medya_devir set durum = 'suresi_doldu', sonuc = oyun.simdi(), sonuc_not = 'Alıcı 48 saat içinde yanıt vermedi.'
   where durum = 'bekliyor' and bitis <= oyun.simdi();
$f$;

create or replace function public.medya_devir_teklif(p_tur text, p_kurum bigint, p_alici text, p_bedel numeric)
returns jsonb language plpgsql security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); k record; a oyun.profiller; e text;
        b numeric := round(coalesce(p_bedel, 0)); alt numeric; v_id bigint;
begin
  if p_tur not in ('tv','gazete','dergi') then raise exception 'Geçersiz kurum türü.'; end if;
  perform oyun.medya_devir_sure_tick();
  perform pg_advisory_xact_lock(99871, hashtext(p_tur || ':' || p_kurum::text));
  select * into a from oyun.profiller x where lower(x.kad) = lower(btrim(coalesce(p_alici, '')));
  if a.id is null then
    if (select count(*) from oyun.profiller x where lower(x.ad_soyad) = lower(btrim(coalesce(p_alici, '')))) > 1 then
      raise exception 'Bu adla birden fazla oyuncu var. Alıcının kullanıcı adını yaz.'; end if;
    select * into a from oyun.profiller x where lower(x.ad_soyad) = lower(btrim(coalesce(p_alici, '')));
  end if;
  if a.id is null then raise exception 'Alıcı bulunamadı. Oyuncunun kullanıcı adını tam yaz.'; end if;
  e := oyun.medya_devir_engel(p_tur, p_kurum, p.id, a.id);
  if e is not null then raise exception '%', e; end if;
  select * into k from oyun.medya_kurum(p_tur, p_kurum);
  alt := greatest(10000, ceil(k.kasa));
  if b <> coalesce(p_bedel, 0) or b < alt or b > 1000000000 then
    raise exception 'Devir bedeli % ₺ ile 1 milyar ₺ arasında, kuruşsuz olmalı (alt sınır kurum kasasıdır, en az 10.000 ₺).', oyun.tl(alt); end if;
  if exists (select 1 from oyun.medya_devir d where d.tur = p_tur and d.kurum_id = p_kurum and d.durum = 'bekliyor') then
    raise exception 'Bu kurum için bekleyen bir devir teklifin var. Önce onu geri çek.'; end if;
  if (select count(*) from oyun.medya_devir d where d.satici = p.id and d.durum = 'bekliyor') >= 5 then
    raise exception 'Aynı anda en fazla 5 bekleyen devir teklifin olabilir.'; end if;
  insert into oyun.medya_devir(tur, kurum_id, ad, satici, alici, bedel, kasa_anlik, olusturma, bitis)
    values (p_tur, p_kurum, k.ad, p.id, a.id, b, k.kasa, t, t + interval '48 hours') returning id into v_id;
  perform oyun.bildir(a.id, format('%s sana “%s” (%s) için %s ₺ devir teklifi gönderdi. Kurum kasası: %s ₺. 48 saat içinde Hayat › Medya Devirleri ekranından yanıtla.',
    coalesce(p.ad_soyad, p.kad), k.ad, lower(oyun.medya_tur_ad(p_tur)), oyun.tl(b), oyun.tl(k.kasa)), t);
  return jsonb_build_object('tamam', true, 'id', v_id, 'alici', coalesce(a.ad_soyad, a.kad), 'bedel', b, 'bitis', t + interval '48 hours');
end $f$;

create or replace function public.medya_devir_iptal(p_teklif bigint)
returns jsonb language plpgsql security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); d oyun.medya_devir; t timestamptz := oyun.simdi();
begin
  select * into d from oyun.medya_devir where id = p_teklif for update;
  if d.id is null or d.satici <> p.id then raise exception 'Teklif bulunamadı.'; end if;
  if d.durum <> 'bekliyor' then raise exception 'Bu teklif artık beklemede değil.'; end if;
  update oyun.medya_devir set durum = 'iptal', sonuc = t, sonuc_not = 'Satıcı teklifi geri çekti.' where id = d.id;
  perform oyun.bildir(d.alici, format('“%s” için sana gönderilen devir teklifi satıcı tarafından geri çekildi.', d.ad), t);
  return jsonb_build_object('tamam', true);
end $f$;

create or replace function public.medya_devir_yanit(p_teklif bigint, p_kabul boolean)
returns jsonb language plpgsql security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); d oyun.medya_devir; t timestamptz := oyun.simdi(); k record; e text;
        harc numeric; sk text; ak text;
begin
  select * into d from oyun.medya_devir where id = p_teklif for update;
  if d.id is null or d.alici <> p.id then raise exception 'Teklif bulunamadı.'; end if;
  if d.durum <> 'bekliyor' then raise exception 'Bu teklif artık beklemede değil.'; end if;
  if d.bitis <= t then
    update oyun.medya_devir set durum = 'suresi_doldu', sonuc = t, sonuc_not = 'Alıcı 48 saat içinde yanıt vermedi.' where id = d.id;
    raise exception 'Teklifin süresi dolmuş.'; end if;
  sk := (select coalesce(x.ad_soyad, x.kad) from oyun.profiller x where x.id = d.satici);
  ak := coalesce(p.ad_soyad, p.kad);

  if not coalesce(p_kabul, false) then
    update oyun.medya_devir set durum = 'red', sonuc = t, sonuc_not = 'Alıcı reddetti.' where id = d.id;
    perform oyun.bildir(d.satici, format('%s, “%s” için verdiğin %s ₺ devir teklifini reddetti.', ak, d.ad, oyun.tl(d.bedel)), t);
    return jsonb_build_object('tamam', true, 'durum', 'red');
  end if;

  perform pg_advisory_xact_lock(99871, hashtext(d.tur || ':' || d.kurum_id::text));
  if d.tur = 'tv' then perform 1 from oyun.tv_kanal where id = d.kurum_id for update;
  elsif d.tur = 'gazete' then perform 1 from oyun.oyuncu_gazeteleri where id = d.kurum_id for update;
  else perform 1 from oyun.karikatur_dergi where id = d.kurum_id for update; end if;

  e := oyun.medya_devir_engel(d.tur, d.kurum_id, d.satici, d.alici);
  select * into k from oyun.medya_kurum(d.tur, d.kurum_id);
  if e is null and k.kasa < d.kasa_anlik then
    e := format('Teklif verildikten sonra kurum kasası %s ₺''den %s ₺''ye düştü; teklif geçersiz sayıldı. Satıcı yeni teklif gönderebilir.',
                oyun.tl(d.kasa_anlik), oyun.tl(k.kasa)); end if;
  if e is not null then
    update oyun.medya_devir set durum = 'gecersiz', sonuc = t, sonuc_not = e where id = d.id;
    perform oyun.bildir(d.satici, format('“%s” devir teklifin geçersiz oldu: %s', d.ad, e), t);
    return jsonb_build_object('tamam', false, 'durum', 'gecersiz', 'neden', e);
  end if;

  harc := round(d.bedel * 0.02);
  perform oyun.para_islem(d.alici, -d.bedel, 'sirket', format('%s devralındı: %s', oyun.medya_tur_ad(d.tur), d.ad), t);
  perform oyun.para_islem(d.satici, d.bedel - harc, 'sirket', format('%s devredildi: %s (%%2 devir harcı düşüldü)', oyun.medya_tur_ad(d.tur), d.ad), t, harc);
  perform oyun.hazine_kaydet('diger_gelir', harc / oyun.pazar_tl_milyar(), 'Medya kurumu devir harcı');

  if d.tur = 'tv' then
    update oyun.tv_kanal set sahip = d.alici where id = d.kurum_id;
    insert into oyun.tv_hareket(kanal_id, zaman, tutar, tur, aciklama) values (d.kurum_id, t, 0, 'devir', format('Kanal %s tarafından %s adlı oyuncuya devredildi', sk, ak));
  elsif d.tur = 'gazete' then
    update oyun.oyuncu_gazeteleri set sahip = d.alici where id = d.kurum_id;
    insert into oyun.gazete_hareket(gazete_id, zaman, tutar, tur, aciklama) values (d.kurum_id, t, 0, 'devir', format('Gazete %s tarafından %s adlı oyuncuya devredildi', sk, ak));
  else
    update oyun.karikatur_dergi set sahip = d.alici where id = d.kurum_id;
  end if;

  update oyun.medya_devir set durum = 'kabul', sonuc = t, sonuc_not = 'Devir tamamlandı.' where id = d.id;
  insert into oyun.ticaret_devir_kayit(tur, varlik_id, satici, alici, bedel, pay, zaman, aciklama)
    values ('medya_' || d.tur, d.kurum_id, d.satici, d.alici, d.bedel, 100, t,
            format('%s “%s” %s ₺ bedelle devredildi', oyun.medya_tur_ad(d.tur), d.ad, oyun.tl(d.bedel)));
  perform oyun.masak_cift_kontrol(d.satici, d.alici, d.bedel);
  perform oyun.olay('basin', format('Medyada el değiştirme: %s “%s”, %s tarafından %s adlı oyuncuya devredildi.', lower(oyun.medya_tur_ad(d.tur)), d.ad, sk, ak), null, null, t);
  perform oyun.bildir(d.satici, format('Devir tamamlandı: “%s” %s ₺ bedelle %s adlı oyuncuya geçti. Hesabına %s ₺ yattı (%%2 devir harcı: %s ₺).',
    d.ad, oyun.tl(d.bedel), ak, oyun.tl(d.bedel - harc), oyun.tl(harc)), t);
  perform oyun.bildir(d.alici, format('Hayırlı olsun! “%s” artık senin. Kasa (%s ₺), aboneler, takipçiler ve yazar/sunucu sözleşmeleri sana geçti.', d.ad, oyun.tl(k.kasa)), t);
  return jsonb_build_object('tamam', true, 'durum', 'kabul', 'tur', d.tur, 'kurum', d.kurum_id, 'ad', d.ad, 'bedel', d.bedel);
end $f$;

create or replace function public.medya_devirlerim()
returns jsonb language plpgsql security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi();
begin
  perform oyun.medya_devir_sure_tick();
  return jsonb_build_object(
    'kurumlar', coalesce((select jsonb_agg(jsonb_build_object('tur', x.tur, 'tur_ad', oyun.medya_tur_ad(x.tur), 'id', x.id, 'ad', x.ad, 'kasa', x.kasa,
          'alt', greatest(10000, ceil(x.kasa)), 'engel', oyun.medya_devir_engel(x.tur, x.id, p.id, null),
          'bekleyen', exists (select 1 from oyun.medya_devir d where d.tur = x.tur and d.kurum_id = x.id and d.durum = 'bekliyor')) order by x.tur)
      from (select 'tv' tur, id, ad, kasa from oyun.tv_kanal where sahip = p.id and aktif
            union all select 'gazete', id, ad, kasa from oyun.oyuncu_gazeteleri where sahip = p.id and aktif
            union all select 'dergi', id, ad, kasa from oyun.karikatur_dergi where sahip = p.id and aktif) x), '[]'::jsonb),
    'gelen', coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'tur', d.tur, 'tur_ad', oyun.medya_tur_ad(d.tur), 'ad', d.ad, 'bedel', d.bedel,
          'kasa_anlik', d.kasa_anlik, 'kasa', (select k.kasa from oyun.medya_kurum(d.tur, d.kurum_id) k),
          'satici', (select coalesce(x.ad_soyad, x.kad) from oyun.profiller x where x.id = d.satici), 'bitis', d.bitis) order by d.olusturma desc)
      from oyun.medya_devir d where d.alici = p.id and d.durum = 'bekliyor'), '[]'::jsonb),
    'giden', coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'tur', d.tur, 'tur_ad', oyun.medya_tur_ad(d.tur), 'ad', d.ad, 'bedel', d.bedel,
          'alici', (select coalesce(x.ad_soyad, x.kad) from oyun.profiller x where x.id = d.alici), 'durum', d.durum, 'not', d.sonuc_not,
          'bitis', d.bitis, 'sonuc', d.sonuc) order by d.olusturma desc)
      from (select * from oyun.medya_devir where satici = p.id and (durum = 'bekliyor' or sonuc > t - interval '7 days') order by olusturma desc limit 20) d), '[]'::jsonb),
    'harc_oran', 2, 'sure_saat', 48);
end $f$;

revoke all on function public.medya_devir_teklif(text,bigint,text,numeric), public.medya_devir_iptal(bigint),
  public.medya_devir_yanit(bigint,boolean), public.medya_devirlerim() from public, anon;
grant execute on function public.medya_devir_teklif(text,bigint,text,numeric), public.medya_devir_iptal(bigint),
  public.medya_devir_yanit(bigint,boolean), public.medya_devirlerim() to authenticated;

-- medya_devir_dergi_kasa_20261202
create or replace function oyun.medya_kurum(p_tur text, p_id bigint, out sahip uuid, out aktif boolean, out ad text, out kasa numeric)
language plpgsql stable set search_path to '' as $f$
begin
  if p_tur = 'tv' then select k.sahip, k.aktif, k.ad, k.kasa into sahip, aktif, ad, kasa from oyun.tv_kanal k where k.id = p_id;
  elsif p_tur = 'gazete' then select g.sahip, g.aktif, g.ad, g.kasa into sahip, aktif, ad, kasa from oyun.oyuncu_gazeteleri g where g.id = p_id;
  elsif p_tur = 'dergi' then
    -- Dergi "kasası" cüzdana çekilemeyen satış sayacıdır; devirde para sayılmaz (kilitli gelir nakde çevrilemesin).
    select d.sahip, d.aktif, d.ad, 0::numeric into sahip, aktif, ad, kasa from oyun.karikatur_dergi d where d.id = p_id;
  end if;
  kasa := coalesce(kasa, 0);
end $f$;

-- medya_devir_bildirim_metni_20261202
do $$
declare d text := pg_get_functiondef('public.medya_devir_teklif(text,bigint,text,numeric)'::regprocedure);
begin
  if position('Hayat › Medya Devirleri ekranından yanıtla' in d) = 0 then raise exception 'metin bulunamadı'; end if;
  execute replace(d, 'Hayat › Medya Devirleri ekranından yanıtla', 'Menü › Medya Devirleri ekranından (ya da TV, gazete, dergi ekranlarındaki karttan) yanıtla');
end $$;