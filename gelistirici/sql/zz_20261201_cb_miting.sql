-- =====================================================================
--  01.12.2026 · CUMHURBAŞKANI ADAYI MİTİNGLERİ + OTOBÜS KALDIRMA
--  İstek (Ercan): "Oyunda cumhurbaşkanı adayları miting yapabilsin, otobüs kaldırabilsin."
--
--  Önce: CB adayı seçim başına yalnız BİR miting, yalnız KENDİ ilinde yapabiliyordu.
--  Şimdi (tur = 'cb'):
--    • Kesin CB adayı (cb ya da cb2 seçiminin adayı) 81 ilin istediğinde miting düzenler.
--    • Günde en fazla 3 CB mitingi; kendi iki mitingi arasında en az 2 saat (yol);
--      aynı ile 24 saatte bir. Miting, o seçimin oy verme saati başlamadan biter (seçim yasağı).
--    • Bedel büyük sahne + güvenlik: il miting bedelinin 2 katı. Ödeme: cüzdan ya da
--      (partili adaysa) parti kasası — partinin resmî adayının kampanyası partiden ödenebilir.
--    • Planlanınca o ilde son 14 günde oyuna girmiş oyunculara ve partinin il üyelerine haber gider.
--    • Aday mitingi başlamadan iptal edebilir: bedel ve otobüs ücretleri ödeyene iade.
--      Adaylıktan çekilen / elenen adayın başlamamış mitingleri kendiliğinden iptal (5 dk'lık iş).
--    • Otobüs: mevcut miting otobüsü altyapısı (40 koltuk, bir ilden en çok 10 otobüs, ücretsiz koltuk).
--      CB mitinginde otobüsü aday (cüzdandan) ya da partinin GB'si / yetkili GBY'si (kasadan) kaldırır.
--  Eski uygulamalar: eski "Canlı meydan mitingi planla" düğmesi (miting_duzenle) CB seçiminde artık
--  bu sisteme yönlenir (aday kendi ilinde, sınırsız tek-hak yerine günde 3 kuralıyla miting yapar).
--  Oyuncu verisi değişmez; yalnız izin listesi genişler, sütun ve fonksiyon eklenir.
-- =====================================================================

do $$ begin
  alter table oyun.mitingler drop constraint if exists mitingler_tur_chk;
  alter table oyun.mitingler add constraint mitingler_tur_chk check (tur in ('aday','parti','cb'));
end $$;
alter table oyun.mitingler add column if not exists kampanya_secim bigint references oyun.secimler(id);
create index if not exists mitingler_cb_aday on oyun.mitingler(user_id, bas) where tur = 'cb';

-- Oyuncunun miting yapabileceği CB adaylığı (oylaması henüz başlamamış en yakın cb / cb2 seçimi)
create or replace function oyun.cb_miting_secim(u uuid, t timestamptz) returns oyun.secimler
language sql stable set search_path = '' as $$
  select s.* from oyun.adaylar a join oyun.secimler s on s.id = a.secim_id
  where a.user_id = u and s.tur in ('cb','cb2') and s.durum = 'bekliyor' and s.oy_bas > t
  order by s.oy_bas limit 1
$$;

create or replace function oyun.cb_miting_bedel(p_il smallint) returns numeric language sql stable set search_path = '' as $$
  select 2 * oyun.miting_bedel(p_il)
$$;

-- Kasadan ödeme yetkisi: partili aday (partisinin resmî adayı) ya da partisinin GB / miting yetkili GBY'si
create or replace function oyun.cb_miting_kasa_yetki(u uuid, p_parti bigint) returns boolean
language sql stable set search_path = '' as $$
  select p_parti is not null
     and exists (select 1 from oyun.partiler pa where pa.id = p_parti and not pa.kapali)
     and (select parti_id from oyun.profiller where id = u) = p_parti
$$;

-- Otobüs yetkisi: CB mitinginde partinin yetkilisi kasadan, aday cüzdanından
create or replace function oyun.miting_otobus_yetki(u uuid, m oyun.mitingler) returns text
language sql stable set search_path = '' as $$
  select case
    when m.id is null then null
    when m.tur = 'cb' and m.parti_id is not null and m.parti_id = (select parti_id from oyun.profiller where id = u)
         and oyun.parti_miting_yetki(u) is not null then 'parti'
    when m.tur in ('aday','cb') and m.user_id = u then 'aday'
    when m.parti_id is not null and m.parti_id = (select parti_id from oyun.profiller where id = u) and oyun.parti_miting_yetki(u) is not null then 'parti'
  end
$$;

-- Başlamamış miting silinince otobüs ücretleri ÖDEYENE iade (parti kasası ya da kişinin cüzdanı)
create or replace function oyun.tg_miting_otobus_iade() returns trigger
language plpgsql security definer set search_path = '' as $$
declare r record; n text;
begin
  if old.bas > oyun.simdi() then
    select ad into n from oyun.iller where id = old.il_id;
    for r in select * from oyun.miting_otobus where miting_id = old.id and ucret > 0 loop
      begin
        if r.odeyen_kisi is not null then
          perform oyun.para_islem(r.odeyen_kisi, r.ucret, 'miting', format('%s mitingi iptal: otobüs ücreti iadesi', n), oyun.simdi());
        elsif r.parti_id is not null then
          update oyun.partiler set kasa = kasa + r.ucret where id = r.parti_id;
          insert into oyun.parti_hareket(parti_id, zaman, tutar, aciklama, tur)
            values (r.parti_id, oyun.simdi(), r.ucret, format('%s mitingi iptal: otobüs ücretleri iadesi', n), 'miting');
        end if;
      exception when others then null;   -- hesabı silinen ödeyen: iade atlanır, silme engellenmez
      end;
    end loop;
  end if;
  return old;
end $$;

-- İç iptal: bedel ödeyene iade, koltuk sahiplerine haber, kayıt silinir (otobüs iadesi tetikleyicide)
create or replace function oyun.cb_miting_iptal_ic(p_id bigint, p_neden text, t timestamptz) returns void
language plpgsql set search_path = '' as $$
declare m oyun.mitingler; ilad text;
begin
  select * into m from oyun.mitingler where id = p_id and tur = 'cb' and bas > t for update;
  if m.id is null then return; end if;
  select ad into ilad from oyun.iller where id = m.il_id;
  insert into oyun.bildirimler(user_id, zaman, metin)
    select k.user_id, t, format('%s mitingi iptal edildi (%s). Otobüs koltuğun düştü.', ilad, p_neden)
    from oyun.miting_otobus_koltuk k where k.miting_id = m.id;
  delete from oyun.mitingler where id = m.id;
  if m.bedel > 0 then
    begin
      if m.odeyen = 'parti' and exists (select 1 from oyun.partiler where id = m.parti_id) then
        update oyun.partiler set kasa = kasa + m.bedel where id = m.parti_id;
        insert into oyun.parti_hareket(parti_id, zaman, tutar, aciklama, tur)
          values (m.parti_id, t, m.bedel, format('%s CB mitingi iptal edildi, bedel iade', ilad), 'miting');
      else
        perform oyun.para_islem(m.user_id, m.bedel, 'miting', format('%s CB mitingi iptal edildi, bedel iade', ilad), t);
      end if;
    exception when others then null;
    end;
  end if;
  perform oyun.bildir(m.user_id, format('%s mitingin iptal edildi: %s. Bedel ve otobüs ücretleri ödeyene iade edildi.', ilad, p_neden), t);
end $$;

-- ---------------------------------------------------------------------
-- Panel bilgisi
-- ---------------------------------------------------------------------
create or replace function public.cb_miting_bilgi() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); s oyun.secimler; a oyun.adaylar; gun date;
begin
  s := oyun.cb_miting_secim(p.id, t);
  if s.id is null then
    return jsonb_build_object('aday', false, 'mesaj', 'Oylaması başlamamış bir Cumhurbaşkanlığı seçiminde kesin adaylığın yok.');
  end if;
  select * into a from oyun.adaylar where secim_id = s.id and user_id = p.id;
  gun := (t at time zone 'Europe/Istanbul')::date;
  return jsonb_build_object(
    'aday', true, 'secim_id', s.id, 'tur', s.tur, 'oy_bas', s.oy_bas, 'oy_bit', s.oy_bit, 'simdi', t,
    'il_id', p.il_id,
    'parti', oyun.parti_json(a.parti_id),
    'cuzdan', (select round(para) from oyun.cuzdan where user_id = p.id),
    'kasa_yetki', oyun.cb_miting_kasa_yetki(p.id, a.parti_id),
    'kasa', case when oyun.cb_miting_kasa_yetki(p.id, a.parti_id) then (select round(kasa) from oyun.partiler where id = a.parti_id) end,
    'gunluk_sinir', 3,
    'bugun', (select count(*) from oyun.mitingler m where m.user_id = p.id and m.tur = 'cb' and (m.bas at time zone 'Europe/Istanbul')::date = gun),
    'iller', (select jsonb_agg(jsonb_build_object('id', i.id, 'ad', i.ad, 'bedel', oyun.cb_miting_bedel(i.id)) order by i.ad) from oyun.iller i),
    'mitinglerim', (select coalesce(jsonb_agg(jsonb_build_object('id', m.id, 'il', i.ad, 'il_id', m.il_id, 'baslik', m.baslik, 'bas', m.bas, 'bit', m.bit,
        'bedel', m.bedel, 'odeyen', m.odeyen,
        'katilim', (select count(*) from oyun.miting_katilim c where c.miting_id = m.id and c.user_id <> m.user_id),
        'otobus', (select coalesce(sum(o.adet), 0) from oyun.miting_otobus o where o.miting_id = m.id),
        'koltuk', (select count(*) from oyun.miting_otobus_koltuk k where k.miting_id = m.id),
        'cosku', m.cosku) order by m.bas), '[]'::jsonb)
      from oyun.mitingler m join oyun.iller i on i.id = m.il_id
      where m.user_id = p.id and m.tur = 'cb' and m.bit > t - interval '24 hours')
  );
end $$;

-- ---------------------------------------------------------------------
-- CB mitingi düzenle
-- ---------------------------------------------------------------------
create or replace function public.cb_miting_duzenle(p_il int, p_bas timestamptz, p_baslik text, p_kasadan boolean default false)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); s oyun.secimler; a oyun.adaylar; pa oyun.partiler;
        ilad text; b text; bedel numeric; yasak text; mid bigint; gun date; kasadan boolean := coalesce(p_kasadan, false); n int;
begin
  s := oyun.cb_miting_secim(p.id, t);
  if s.id is null then raise exception 'CB mitingi yalnız oylaması başlamamış bir Cumhurbaşkanlığı seçiminin kesin adayı tarafından düzenlenir.'; end if;
  select * into a from oyun.adaylar where secim_id = s.id and user_id = p.id;
  select ad into ilad from oyun.iller where id = p_il;
  if ilad is null then raise exception 'Geçersiz il.'; end if;
  if p_bas is null or p_bas < t + interval '15 minutes' then raise exception 'Mitingi en erken 15 dakika sonrasına koyabilirsin.'; end if;
  if p_bas > t + interval '3 days' then raise exception 'Mitingi en fazla 3 gün sonrasına planlayabilirsin.'; end if;
  if p_bas + interval '1 hour' > s.oy_bas then
    raise exception 'Seçim yasağı: miting, oy verme (%) başlamadan bitmeli.', to_char(s.oy_bas at time zone 'Europe/Istanbul', 'DD.MM HH24:MI');
  end if;
  yasak := oyun.miting_secim_yasagi(p_bas, p_bas + interval '1 hour');
  if yasak is not null then raise exception 'Seçim yasağı: % oy verme saatlerinde miting yapılamaz. Başka bir saat seç.', yasak; end if;
  b := oyun.metin_temizle(p_baslik, 80);
  if length(coalesce(b, '')) < 3 then raise exception 'Miting başlığı en az 3 karakter olmalı.'; end if;
  perform pg_advisory_xact_lock(hashtext('cb_miting:' || p.id::text));
  gun := (p_bas at time zone 'Europe/Istanbul')::date;
  select count(*) into n from oyun.mitingler m where m.user_id = p.id and m.tur = 'cb' and (m.bas at time zone 'Europe/Istanbul')::date = gun;
  if n >= 3 then raise exception 'Bir günde en fazla 3 Cumhurbaşkanlığı mitingi yapabilirsin (o gün % miting planlı).', n; end if;
  if exists (select 1 from oyun.mitingler m where m.user_id = p.id and m.tur = 'cb'
             and m.bas > p_bas - interval '2 hours' and m.bas < p_bas + interval '2 hours') then
    raise exception 'İki mitingin arasında en az 2 saat olmalı (meydandan meydana yol).';
  end if;
  if exists (select 1 from oyun.mitingler m where m.user_id = p.id and m.tur = 'cb' and m.il_id = p_il
             and m.bas > p_bas - interval '24 hours' and m.bas < p_bas + interval '24 hours') then
    raise exception '% meydanında 24 saat içinde zaten mitingin var. Aynı ile 24 saatte bir miting yapılır.', ilad;
  end if;
  if exists (select 1 from oyun.mitingler m where m.il_id = p_il and m.bas < p_bas + interval '1 hour' and m.bit > p_bas) then
    raise exception 'Bu saatte % meydanında başka bir miting var. Başka bir saat seç.', ilad;
  end if;
  bedel := oyun.cb_miting_bedel(p_il::smallint);
  if kasadan then
    if not oyun.cb_miting_kasa_yetki(p.id, a.parti_id) then raise exception 'Parti kasasından yalnız partili aday ödeyebilir; bedeli cüzdanından öde.'; end if;
    select * into pa from oyun.partiler where id = a.parti_id for update;
    if pa.kasa < bedel then
      raise exception '% mitingi için parti kasasında % ₺ olmalı (kasada % ₺ var). Bedeli cüzdanından da ödeyebilirsin.', ilad, oyun.tl(bedel), oyun.tl(pa.kasa);
    end if;
    update oyun.partiler set kasa = kasa - bedel where id = pa.id;
    insert into oyun.parti_hareket(parti_id, zaman, tutar, aciklama, tur)
      values (pa.id, t, -bedel, format('CB adayı %s · %s mitingi (büyük sahne, ses, güvenlik)', p.kad, ilad), 'miting');
  else
    perform oyun.para_islem(p.id, -bedel, 'miting', format('Cumhurbaşkanlığı kampanyası · %s mitingi (büyük sahne, ses, güvenlik)', ilad), t);
  end if;
  insert into oyun.mitingler(user_id, secim_id, il_id, parti_id, baslik, bas, bit, bedel, tur, odeyen, kampanya_secim)
    values (p.id, null, p_il, a.parti_id, b, p_bas, p_bas + interval '1 hour', bedel, 'cb', case when kasadan then 'parti' else 'kisi' end, s.id)
    returning id into mid;
  perform oyun.olay('secim', format('Cumhurbaşkanı adayı %s, %s''de miting yapacak: “%s” (%s).', p.kad, ilad, b,
    to_char(p_bas at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')), p_il::smallint, a.parti_id, t);
  insert into oyun.bildirimler(user_id, zaman, metin)
    select x.id, t, format('🇹🇷 Cumhurbaşkanı adayı %s, %s''de %s meydanında: “%s”. Miting başladığında Gündem''den katılabilirsin.',
      p.kad, to_char(p_bas at time zone 'Europe/Istanbul', 'DD.MM HH24:MI'), ilad, b)
    from oyun.profiller x
    where x.id <> p.id and not coalesce(x.yasakli, false) and x.son_gorulme > t - interval '14 days'
      and (x.il_id = p_il)
    limit 5000;
  return jsonb_build_object('id', mid, 'bedel', bedel, 'il', ilad, 'odeyen', case when kasadan then 'parti' else 'kisi' end);
end $$;

-- Aday (ya da kasadan ödendiyse partinin miting yetkilisi) başlamamış CB mitingini iptal eder
create or replace function public.cb_miting_iptal(p_miting bigint) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); m oyun.mitingler;
begin
  select * into m from oyun.mitingler where id = p_miting and tur = 'cb';
  if m.id is null then raise exception 'CB mitingi bulunamadı.'; end if;
  if m.bas <= t then raise exception 'Başlamış ya da bitmiş miting iptal edilemez.'; end if;
  if not (m.user_id = p.id or (m.odeyen = 'parti' and p.parti_id = m.parti_id and oyun.parti_miting_yetki(p.id) is not null)) then
    raise exception 'CB mitingini yalnız aday (ya da kasadan ödenen mitingde partinin genel başkanı) iptal edebilir.';
  end if;
  perform oyun.cb_miting_iptal_ic(m.id, format('%s tarafından iptal edildi', p.kad), t);
  return public.cb_miting_bilgi();
end $$;

-- Adaylığı düşen / seçimi biten adayın başlamamış CB mitingleri iptal (5 dakikada bir)
create or replace function oyun.cb_miting_temizle() returns void language plpgsql set search_path = '' as $$
declare t timestamptz := oyun.simdi(); r record;
begin
  for r in select m.id from oyun.mitingler m
           where m.tur = 'cb' and m.bas > t
             and not exists (select 1 from oyun.adaylar a join oyun.secimler s on s.id = a.secim_id
                             where a.secim_id = m.kampanya_secim and a.user_id = m.user_id and s.durum = 'bekliyor')
           limit 200 loop
    begin
      perform oyun.cb_miting_iptal_ic(r.id, 'Cumhurbaşkanlığı adaylığın sona erdi', t);
    exception when others then null;
    end;
  end loop;
end $$;

-- ---------------------------------------------------------------------
-- Eski uygulama uyumu: "Canlı meydan mitingi planla" (miting_duzenle) CB seçiminde yeni sisteme gider
-- ---------------------------------------------------------------------
create or replace function public.miting_duzenle(p_secim bigint, p_bas timestamptz, p_baslik text) returns jsonb language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); s oyun.secimler; a oyun.adaylar; b text; bedel numeric; son timestamptz; il smallint; mid bigint;
begin
  select * into s from oyun.secimler where id = p_secim;
  if s.id is null then raise exception 'Seçim bulunamadı.'; end if;
  select * into a from oyun.adaylar where secim_id = s.id and user_id = p.id;
  if a.id is null then raise exception 'Miting yalnızca bu seçimin adayları tarafından düzenlenebilir.'; end if;
  if s.tur in ('cb','cb2') then   /* cb_miting */
    -- eski uygulamada ödeme seçimi yok: cüzdan yetmezse partili aday parti kasasından öder
    il := coalesce(a.il_id, p.il_id);
    return public.cb_miting_duzenle(il::int, p_bas, p_baslik,
      coalesce((select c.para from oyun.cuzdan c where c.user_id = p.id), 0) < oyun.cb_miting_bedel(il)
      and oyun.cb_miting_kasa_yetki(p.id, a.parti_id));
  end if;
  son := oyun.miting_son_an(s);
  if son <= t then raise exception 'Bu seçimin oylaması bitti.'; end if;
  if p_bas is null or p_bas < t + interval '15 minutes' then raise exception 'Mitingi en erken 15 dakika sonrasına koyabilirsin.'; end if;
  if p_bas > t + interval '3 days' then raise exception 'Mitingi en fazla 3 gün sonrasına planlayabilirsin.'; end if;
  if p_bas + interval '1 hour' > son then raise exception 'Miting oylama bitmeden sona ermeli.'; end if;
  if exists (select 1 from oyun.mitingler where user_id = p.id and secim_id = s.id) then raise exception 'Bu seçim için zaten bir miting düzenledin.'; end if;
  b := oyun.metin_temizle(p_baslik, 80);
  if length(b) < 3 then raise exception 'Miting başlığı en az 3 karakter olmalı.'; end if;
  il := coalesce(a.il_id, p.il_id);
  if exists (select 1 from oyun.mitingler m where m.il_id = il and m.bas < p_bas + interval '1 hour' and m.bit > p_bas) then
    raise exception 'Bu saatte ilde başka bir miting var. Meydan dolu; başka bir saat seç.';
  end if;
  bedel := oyun.miting_bedel(il);
  perform oyun.para_islem(p.id, -bedel, 'miting', format('%s mitingi (ses sistemi, sahne, ulaşım)', (select ad from oyun.iller where id = il)), t);
  insert into oyun.mitingler(user_id, secim_id, il_id, parti_id, baslik, bas, bit, bedel)
    values (p.id, s.id, il, p.parti_id, b, p_bas, p_bas + interval '1 hour', bedel) returning id into mid;
  perform oyun.olay('secim', format('%s, %s mitingi düzenleyecek: “%s” (%s).', p.kad,
    (select ad from oyun.iller where id = il), b, to_char(p_bas at time zone 'Europe/Istanbul', 'DD.MM HH24:MI')), il, p.parti_id, t);
  return jsonb_build_object('id', mid, 'bedel', bedel);
end $$;

-- Eski Gündem kartı: CB seçiminde hak, günlük 3 CB mitingi dolmadıkça açık görünür
create or replace function public.miting_haklarim() returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('secim_id', s.id, 'tur', s.tur,
      'son', case when s.tur in ('cb','cb2') then s.oy_bas else oyun.miting_son_an(s) end,
      'bedel', case when s.tur in ('cb','cb2') then oyun.cb_miting_bedel(coalesce(a.il_id, p.il_id)) else oyun.miting_bedel(coalesce(a.il_id, p.il_id)) end,
      'il', (select ad from oyun.iller where id = coalesce(a.il_id, p.il_id)),
      'cb', s.tur in ('cb','cb2'),
      'duzenledi', case when s.tur in ('cb','cb2')
                        then (select count(*) from oyun.mitingler m where m.user_id = p.id and m.tur = 'cb'
                              and (m.bas at time zone 'Europe/Istanbul')::date = (oyun.simdi() at time zone 'Europe/Istanbul')::date) >= 3
                        else exists (select 1 from oyun.mitingler m where m.user_id = p.id and m.secim_id = s.id) end) order by s.id), '[]'::jsonb)
  from oyun.adaylar a join oyun.secimler s on s.id = a.secim_id join oyun.profiller p on p.id = a.user_id
  where a.user_id = auth.uid() and s.durum = 'bekliyor'
    and case when s.tur in ('cb','cb2') then s.oy_bas > oyun.simdi() + interval '75 minutes'
             else oyun.miting_son_an(s) > oyun.simdi() + interval '75 minutes' end
$$;

-- ---------------------------------------------------------------------
-- Yetkiler ve zamanlayıcı
-- ---------------------------------------------------------------------
revoke all on function oyun.cb_miting_secim(uuid, timestamptz), oyun.cb_miting_bedel(smallint), oyun.cb_miting_kasa_yetki(uuid, bigint),
  oyun.cb_miting_iptal_ic(bigint, text, timestamptz), oyun.cb_miting_temizle() from public, anon, authenticated;
revoke all on function public.cb_miting_bilgi(), public.cb_miting_duzenle(int, timestamptz, text, boolean), public.cb_miting_iptal(bigint) from public, anon;
grant execute on function public.cb_miting_bilgi(), public.cb_miting_duzenle(int, timestamptz, text, boolean), public.cb_miting_iptal(bigint) to authenticated;

do $$ begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('cb-miting-temizle', '*/5 * * * *', 'select oyun.cb_miting_temizle()');
  end if;
end $$;
