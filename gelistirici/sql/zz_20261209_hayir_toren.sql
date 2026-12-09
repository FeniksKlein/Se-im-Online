-- =====================================================================
--  09.12.2026 · 2026.12.09-17  HAYIR ESERİ AÇILIŞ TÖRENİ
--  İstek (Ercan): "Açılış töreni ve o törene oyuncuların, protokolün katılabilmesi ve bağışçının konuşma yapması vs ekle."
--
--  · Her eser açılınca tören kendiliğinden planlanır: en az 3 saat sonraki ilk 21.00 (TSİ), 45 dakika. Bağışçı saati bir kez
--    değiştirebilir (1 saat – 7 gün sonrası, 15 dakikalık dilimler). Plan haberi Gündem'e düşer, il oyuncularına ve protokole bildirim.
--  · Protokol sırası (devlet protokolüne yakın): Bağışçı, Cumhurbaşkanı, TBMM Başkanı, CB Yardımcısı, Bakan, İl Valisi, Belediye
--    Başkanı, ilin milletvekilleri, katkı veren hayırseverler (ortak eserde %10+), bağışçının davetlileri (en çok 5).
--    Hak sahibi "Protokolde yerini al" der; herkes izleyici olarak katılabilir.
--  · Konuşma: bağışçı (en çok 5) ve protokoldekiler (en çok 3); 10–1000 karakter; küfür, bölücü içerik, bağlantı süzgeci ve
--    susturma kuralları sohbetle aynı. İzleyiciler konuşmalara tepki verir (👏 alkış, 🎉 tebrik, ❤️ gönül). Moderatör konuşma gizler.
--  · Kurdele: bağışçı tören başladıktan 5 dakika sonra kurdeleyi keser, tören biter; kesmezse süre sonunda kendiliğinden biter.
--    Kapanış haberi: protokol, katılımcı ve alkış sayısı, bağışçının konuşmasından kısa alıntı.
--  · Yük: tören ekranı yalnız açıkken 5 sn'de bir okur (son 100 konuşma); zamanlayıcı dakikada bir yalnız başlayan/biten törenlere bakar.
-- =====================================================================

create table if not exists oyun.hayir_toren (
  id bigserial primary key,
  eser_id bigint not null unique,
  il_id smallint not null,
  bas timestamptz not null,
  bit timestamptz not null,
  zaman_degisti boolean not null default false,
  kurdele_at timestamptz,
  basladi_bildirim boolean not null default false,
  kapanis_at timestamptz
);
create index if not exists hayir_toren_bas_idx on oyun.hayir_toren (bas) where kapanis_at is null;
alter table oyun.hayir_toren enable row level security;

create table if not exists oyun.hayir_toren_katilim (
  toren_id bigint not null references oyun.hayir_toren(id),
  user_id uuid not null,
  protokol boolean not null default false,
  rol text,
  sira int,
  zaman timestamptz not null,
  primary key (toren_id, user_id)
);
alter table oyun.hayir_toren_katilim enable row level security;

create table if not exists oyun.hayir_toren_davet (
  toren_id bigint not null references oyun.hayir_toren(id),
  user_id uuid not null,
  zaman timestamptz not null,
  primary key (toren_id, user_id)
);
alter table oyun.hayir_toren_davet enable row level security;

create table if not exists oyun.hayir_toren_soz (
  id bigserial primary key,
  toren_id bigint not null references oyun.hayir_toren(id),
  user_id uuid not null,
  rol text not null,
  metin text not null,
  zaman timestamptz not null,
  gizli boolean not null default false
);
create index if not exists hayir_toren_soz_idx on oyun.hayir_toren_soz (toren_id, id);
alter table oyun.hayir_toren_soz enable row level security;

create table if not exists oyun.hayir_toren_tepki (
  soz_id bigint not null references oyun.hayir_toren_soz(id),
  user_id uuid not null,
  tur text not null check (tur in ('alkis', 'tebrik', 'gonul')),
  primary key (soz_id, user_id)
);
create index if not exists hayir_toren_tepki_soz_idx on oyun.hayir_toren_tepki (soz_id, tur);
alter table oyun.hayir_toren_tepki enable row level security;

-- ---------------------------------------------------------------------
-- Yardımcılar
-- ---------------------------------------------------------------------
create or replace function oyun.hayir_toren_durum(r oyun.hayir_toren) returns text
language sql stable security definer set search_path = '' as $$
  select case when r.kurdele_at is not null or oyun.simdi() >= r.bit then 'bitti'
              when oyun.simdi() >= r.bas then 'canli' else 'plan' end
$$;

-- İlk uygun 21.00 (TSİ), en az p_en_az sonra
create or replace function oyun.hayir_toren_varsayilan(t timestamptz) returns timestamptz
language plpgsql stable security definer set search_path = '' as $$
declare x timestamp := date_trunc('day', t at time zone 'Europe/Istanbul') + interval '21 hours';
begin
  if (x at time zone 'Europe/Istanbul') < t + interval '3 hours' then x := x + interval '1 day'; end if;
  return x at time zone 'Europe/Istanbul';
end $$;

-- Protokol hakkı: en yüksek rol (bağışçı ayrı değerlendirilir)
create or replace function oyun.hayir_protokol_rol(u uuid, p_toren bigint)
returns table(rol text, sira int)
language sql stable security definer set search_path = '' as $$
  with tr as (select t.id, t.il_id, e.id eser_id, e.user_id sahip, e.tutar from oyun.hayir_toren t join oyun.hayir_eser e on e.id = t.eser_id where t.id = p_toren),
  mk as (select m.tur, m.il_id, m.bakanlik from oyun.makamlar m where m.user_id = u and m.bas <= oyun.simdi() and (m.bit is null or m.bit > oyun.simdi()))
  select x.rol, x.sira from (
    select 'Bağışçı'::text rol, 0 sira from tr where tr.sahip = u
    union all select 'Cumhurbaşkanı', 1 from mk where mk.tur = 'cb'
    union all select 'TBMM Başkanı', 2 from mk where mk.tur = 'tbmm'
    union all select 'Cumhurbaşkanı Yardımcısı', 3 from mk where mk.tur = 'cb_yardimcisi'
    union all select coalesce(replace(b.ad, 'Bakanlığı', 'Bakanı'), 'Bakan'), 4 from mk left join oyun.bakanliklar b on b.kod = mk.bakanlik where mk.tur = 'bakan'
    union all select 'Vali', 5 from tr where exists (select 1 from oyun.icisleri_atama a where a.hedef = u and a.tur = 'vali' and a.durum = 'aktif'
                                                     and a.il_id = tr.il_id and (a.bitis is null or a.bitis > oyun.simdi()))
    union all select 'Belediye Başkanı', 6 from mk, tr where mk.tur = 'bel' and mk.il_id = tr.il_id
    union all select 'Milletvekili', 7 from mk, tr where mk.tur = 'mv' and mk.il_id = tr.il_id
    union all select 'Katkı veren hayırsever', 8 from tr where exists (select 1 from oyun.hayir_bagis b where b.eser_id = tr.eser_id and b.user_id = u and b.user_id <> tr.sahip and b.tutar >= tr.tutar * 0.10)
    union all select 'Davetli', 9 from oyun.hayir_toren_davet d where d.toren_id = p_toren and d.user_id = u
  ) x order by x.sira limit 1
$$;

-- Protokole çağrılacak makam sahipleri (bildirim için)
create or replace function oyun.hayir_protokol_kisiler(p_il smallint) returns setof uuid
language sql stable security definer set search_path = '' as $$
  select distinct m.user_id from oyun.makamlar m
   where m.bas <= oyun.simdi() and (m.bit is null or m.bit > oyun.simdi())
     and (m.tur in ('cb', 'tbmm', 'cb_yardimcisi', 'bakan') or (m.tur in ('bel', 'mv') and m.il_id = p_il))
  union
  select a.hedef from oyun.icisleri_atama a where a.tur = 'vali' and a.durum = 'aktif' and a.il_id = p_il and (a.bitis is null or a.bitis > oyun.simdi())
$$;

create or replace function oyun.hayir_saat_yaz(t timestamptz) returns text
language sql stable security definer set search_path = '' as $$
  select to_char(t at time zone 'Europe/Istanbul', 'DD.MM.YYYY "saat" HH24:MI')
$$;

-- Töreni planla (eser açılınca)
create or replace function oyun.hayir_toren_olustur(p_eser bigint, t timestamptz) returns bigint
language plpgsql security definer set search_path = '' as $$
declare e oyun.hayir_eser; v_id bigint; b timestamptz; il_ad text; u uuid;
begin
  select * into e from oyun.hayir_eser where id = p_eser;
  if e.id is null then return null; end if;
  b := oyun.hayir_toren_varsayilan(t);
  insert into oyun.hayir_toren (eser_id, il_id, bas, bit) values (e.id, e.il_id, b, b + interval '45 minutes')
    on conflict (eser_id) do nothing returning id into v_id;
  if v_id is null then return (select id from oyun.hayir_toren where eser_id = e.id); end if;
  select ad into il_ad from oyun.iller where id = e.il_id;
  perform oyun.ajans_yayinla('hayir_toren_plan:' || v_id, 'yerel', 'Açılış töreni: ' || e.ad,
    e.ad || ' için açılış töreni düzenleniyor. Tarih: ' || oyun.hayir_saat_yaz(b) || '. Tören herkese açık; protokol üyeleri yerini alabilir.',
    'Tören ' || il_ad || ' ilinde yapılacak. Başlangıç: ' || oyun.hayir_saat_yaz(b) || '. Tören 45 dakika sürecek. Bağışçı konuşma yapacak, kurdeleyi kesecek. '
      || 'Protokol: Cumhurbaşkanı, TBMM Başkanı, Cumhurbaşkanı Yardımcıları, bakanlar, il valisi, belediye başkanı ve ilin milletvekilleri. '
      || 'Oyuncular Hayır Eserleri ekranından törene katılabilir.', 45, null, e.il_id, t);
  for u in select x from oyun.hayir_protokol_kisiler(e.il_id) x loop
    if u <> e.user_id then
      perform oyun.bildir(u, format('🎀 Protokole davetlisiniz: %s açılış töreni %s. Hayır Eserleri › Açılış törenleri.', e.ad, oyun.hayir_saat_yaz(b)), t);
    end if;
  end loop;
  perform oyun.bildir(e.user_id, format('🎀 Eserinin açılış töreni %s için planlandı. Saati bir kez değiştirebilir, protokole en çok 5 kişi davet edebilirsin.', oyun.hayir_saat_yaz(b)), t);
  return v_id;
end $$;

-- Kapanış: haber (bir kez)
create or replace function oyun.hayir_toren_kapat(p_toren bigint, t timestamptz) returns void
language plpgsql security definer set search_path = '' as $$
declare r oyun.hayir_toren; e oyun.hayir_eser; il_ad text; kat int; alk int; prot text; alinti text;
begin
  select * into r from oyun.hayir_toren where id = p_toren for update;
  if r.id is null or r.kapanis_at is not null then return; end if;
  select * into e from oyun.hayir_eser where id = r.eser_id;
  select ad into il_ad from oyun.iller where id = r.il_id;
  select count(*) into kat from oyun.hayir_toren_katilim where toren_id = r.id;
  select count(*) into alk from oyun.hayir_toren_tepki tp join oyun.hayir_toren_soz s on s.id = tp.soz_id where s.toren_id = r.id;
  select string_agg(k.rol || ' ' || oyun.hayir_gorunen(k.user_id), ', ' order by k.sira, k.zaman) into prot
    from oyun.hayir_toren_katilim k where k.toren_id = r.id and k.protokol and k.sira between 1 and 7;
  select left(s.metin, 220) into alinti from oyun.hayir_toren_soz s where s.toren_id = r.id and s.user_id = e.user_id and not s.gizli order by s.id limit 1;
  update oyun.hayir_toren set kapanis_at = t where id = r.id;
  perform oyun.ajans_yayinla('hayir_toren_kapanis:' || r.id, 'yerel', e.ad || ' törenle açıldı',
    case when r.kurdele_at is not null then 'Kurdeleyi ' || oyun.hayir_gorunen(e.user_id) || ' kesti. ' else '' end
      || 'Törene ' || kat || ' kişi katıldı' || case when prot is not null then '; protokolde ' || prot || ' yer aldı.' else '.' end,
    e.ad || ' için ' || il_ad || ' ilinde düzenlenen açılış töreni tamamlandı. Törene ' || kat || ' kişi katıldı, konuşmalar ' || alk || ' tepki aldı.'
      || case when prot is not null then E'\n\nProtokol: ' || prot || '.' else '' end
      || case when alinti is not null then E'\n\nBağışçı ' || oyun.hayir_gorunen(e.user_id) || ' konuşmasında şunları söyledi: “' || alinti || case when length(alinti) >= 220 then '…' else '' end || '”' else '' end,
    case when e.tur = 'anit' then 80 else 55 end, null, r.il_id, t);
end $$;

-- ---------------------------------------------------------------------
-- RPC: tören görünümü
-- ---------------------------------------------------------------------
create or replace function public.hayir_toren(p_toren bigint)
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); r oyun.hayir_toren; e oyun.hayir_eser; tr oyun.hayir_tur; d text; hak_rol text; k oyun.hayir_toren_katilim; soz_say int; v_mod boolean;
begin
  select * into r from oyun.hayir_toren where id = p_toren;
  if r.id is null then raise exception 'Tören bulunamadı.'; end if;
  select * into e from oyun.hayir_eser where id = r.eser_id;
  select * into tr from oyun.hayir_tur where kod = e.tur;
  d := oyun.hayir_toren_durum(r);
  if d = 'bitti' and r.kapanis_at is null then perform oyun.hayir_toren_kapat(r.id, oyun.simdi()); end if;
  if p.id is not null then
    select x.rol into hak_rol from oyun.hayir_protokol_rol(p.id, r.id) x;
    select * into k from oyun.hayir_toren_katilim where toren_id = r.id and user_id = p.id;
    select count(*) into soz_say from oyun.hayir_toren_soz where toren_id = r.id and user_id = p.id;
    v_mod := oyun.yetkili(p.id, 'sohbet_tum');
  end if;
  return jsonb_build_object(
    'id', r.id, 'durum', d, 'bas', r.bas, 'bit', r.bit, 'kurdele_at', r.kurdele_at, 'simdi', oyun.simdi(),
    'eser', jsonb_build_object('id', e.id, 'ad', e.ad, 'simge', tr.simge, 'tur_ad', tr.ad, 'il', e.il_id, 'il_ad', (select ad from oyun.iller where id = e.il_id),
                               'kad', (select kad from oyun.profiller where id = e.user_id), 'bagisci', oyun.hayir_gorunen(e.user_id), 'tutar', e.tutar,
                               'ulke_sira', e.ulke_sira, 'ulke_sinir', tr.ulke_sinir),
    'katilimci', (select count(*) from oyun.hayir_toren_katilim where toren_id = r.id),
    'protokol', coalesce((select jsonb_agg(jsonb_build_object('kad', z.kad, 'ad', oyun.hayir_gorunen(x.user_id), 'rol', x.rol) order by x.sira, x.zaman)
                  from oyun.hayir_toren_katilim x join oyun.profiller z on z.id = x.user_id where x.toren_id = r.id and x.protokol), '[]'::jsonb),
    'davetliler', coalesce((select jsonb_agg(jsonb_build_object('kad', z.kad, 'ad', oyun.hayir_gorunen(x.user_id)) order by x.zaman)
                  from oyun.hayir_toren_davet x join oyun.profiller z on z.id = x.user_id where x.toren_id = r.id), '[]'::jsonb),
    'sozler', coalesce((select jsonb_agg(q order by (q->>'id')::bigint) from (
                  select jsonb_build_object('id', s.id, 'kad', z.kad, 'ad', oyun.hayir_gorunen(s.user_id), 'rol', s.rol, 'metin', s.metin, 'zaman', s.zaman,
                    'alkis', (select count(*) from oyun.hayir_toren_tepki tp where tp.soz_id = s.id and tp.tur = 'alkis'),
                    'tebrik', (select count(*) from oyun.hayir_toren_tepki tp where tp.soz_id = s.id and tp.tur = 'tebrik'),
                    'gonul', (select count(*) from oyun.hayir_toren_tepki tp where tp.soz_id = s.id and tp.tur = 'gonul'),
                    'benim', (select tp.tur from oyun.hayir_toren_tepki tp where tp.soz_id = s.id and tp.user_id = p.id)) q
                  from oyun.hayir_toren_soz s join oyun.profiller z on z.id = s.user_id
                  where s.toren_id = r.id and not s.gizli order by s.id desc limit 100) y), '[]'::jsonb),
    'ben', case when p.id is null then null else jsonb_build_object(
      'katildi', k.user_id is not null, 'protokolde', coalesce(k.protokol, false), 'hak', hak_rol,
      'bagisci', e.user_id = p.id,
      'konusabilir', d = 'canli' and (e.user_id = p.id or coalesce(k.protokol, false)),
      'kalan_soz', greatest(0, case when e.user_id = p.id then 5 else 3 end - coalesce(soz_say, 0)),
      'kurdele', e.user_id = p.id and d = 'canli' and oyun.simdi() >= r.bas + interval '5 minutes',
      'zaman_degistir', e.user_id = p.id and d = 'plan' and not r.zaman_degisti,
      'davet_hakki', case when e.user_id = p.id and d <> 'bitti' then greatest(0, 5 - (select count(*) from oyun.hayir_toren_davet where toren_id = r.id)) else 0 end,
      'mod', coalesce(v_mod, false)) end);
end $$;

-- RPC: yaklaşan ve canlı törenler (Türkiye geneli, en çok 30)
create or replace function public.hayir_torenler()
returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(x order by (x->>'bas')), '[]'::jsonb) from (
    select jsonb_build_object('id', r.id, 'bas', r.bas, 'bit', r.bit, 'durum', oyun.hayir_toren_durum(r), 'eser', e.ad, 'simge', t.simge,
             'il', r.il_id, 'il_ad', i.ad, 'katilimci', (select count(*) from oyun.hayir_toren_katilim k where k.toren_id = r.id)) x
      from oyun.hayir_toren r join oyun.hayir_eser e on e.id = r.eser_id join oyun.hayir_tur t on t.kod = e.tur join oyun.iller i on i.id = r.il_id
     where r.kapanis_at is null and r.kurdele_at is null and r.bit > oyun.simdi()
     order by r.bas limit 30) z
$$;

-- RPC: katıl (izleyici ya da protokol)
create or replace function public.hayir_toren_katil(p_toren bigint, p_protokol boolean default false)
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); r oyun.hayir_toren; hak_rol text; hak_sira int; t timestamptz := oyun.simdi();
begin
  if p.id is null then raise exception 'Oturum bulunamadı.'; end if;
  if p.yasakli then raise exception 'Hesabın bu işlem için uygun değil.'; end if;
  select * into r from oyun.hayir_toren where id = p_toren;
  if r.id is null then raise exception 'Tören bulunamadı.'; end if;
  if oyun.hayir_toren_durum(r) = 'bitti' then raise exception 'Bu tören sona erdi.'; end if;
  if coalesce(p_protokol, false) then
    select x.rol, x.sira into hak_rol, hak_sira from oyun.hayir_protokol_rol(p.id, r.id) x;
    if hak_rol is null then raise exception 'Bu törende protokol yerin yok. İzleyici olarak katılabilirsin.'; end if;
    insert into oyun.hayir_toren_katilim (toren_id, user_id, protokol, rol, sira, zaman) values (r.id, p.id, true, hak_rol, hak_sira, t)
      on conflict (toren_id, user_id) do update set protokol = true, rol = excluded.rol, sira = excluded.sira;
  else
    insert into oyun.hayir_toren_katilim (toren_id, user_id, protokol, zaman) values (r.id, p.id, false, t) on conflict do nothing;
  end if;
  return public.hayir_toren(r.id);
end $$;

-- RPC: konuşma
create or replace function public.hayir_toren_konus(p_toren bigint, p_metin text)
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); r oyun.hayir_toren; e oyun.hayir_eser; k oyun.hayir_toren_katilim; m text := btrim(coalesce(p_metin, '')); t timestamptz := oyun.simdi(); rol text; sinir int;
begin
  if p.id is null then raise exception 'Oturum bulunamadı.'; end if;
  if p.yasakli then raise exception 'Hesabın bu işlem için uygun değil.'; end if;
  select * into r from oyun.hayir_toren where id = p_toren for update;
  if r.id is null then raise exception 'Tören bulunamadı.'; end if;
  if oyun.hayir_toren_durum(r) <> 'canli' then raise exception 'Konuşmalar yalnız tören sırasında yapılır.'; end if;
  select * into e from oyun.hayir_eser where id = r.eser_id;
  select * into k from oyun.hayir_toren_katilim where toren_id = r.id and user_id = p.id;
  if e.user_id = p.id then
    rol := 'Bağışçı'; sinir := 5;
    insert into oyun.hayir_toren_katilim (toren_id, user_id, protokol, rol, sira, zaman) values (r.id, p.id, true, 'Bağışçı', 0, t)
      on conflict (toren_id, user_id) do update set protokol = true, rol = 'Bağışçı', sira = 0;
  elsif coalesce(k.protokol, false) then
    rol := k.rol; sinir := 3;
  else
    raise exception 'Törende yalnız bağışçı ve protokoldekiler konuşma yapar. Protokol yerin varsa önce yerini al.';
  end if;
  perform oyun.yazabilir_mi(p, t);
  if length(m) < 10 then raise exception 'Konuşma en az 10 karakter olmalı.'; end if;
  if length(m) > 1000 then raise exception 'Konuşma en çok 1000 karakter olabilir.'; end if;
  if oyun.kufurlu(m) then raise exception 'Konuşmanda uygunsuz bir ifade var.'; end if;
  if oyun.bolucu(m) then raise exception 'Bu içerik oyun kurallarına aykırı.'; end if;
  if oyun.baglanti_var(m) then raise exception 'Oyunda bağlantı (link) paylaşmak yasak.'; end if;
  if (select count(*) from oyun.hayir_toren_soz where toren_id = r.id and user_id = p.id) >= sinir then
    raise exception 'Bu törendeki konuşma hakkın doldu (% konuşma).', sinir;
  end if;
  insert into oyun.hayir_toren_soz (toren_id, user_id, rol, metin, zaman) values (r.id, p.id, rol, m, t);
  update oyun.profiller set son_mesaj = t where id = p.id;
  return public.hayir_toren(r.id);
end $$;

-- RPC: tepki (aynı türe ikinci dokunuş geri alır)
create or replace function public.hayir_toren_tepki(p_soz bigint, p_tur text)
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); s oyun.hayir_toren_soz; r oyun.hayir_toren; eski text;
begin
  if p.id is null then raise exception 'Oturum bulunamadı.'; end if;
  if p_tur not in ('alkis', 'tebrik', 'gonul') then raise exception 'Geçersiz tepki.'; end if;
  select * into s from oyun.hayir_toren_soz where id = p_soz and not gizli;
  if s.id is null then raise exception 'Konuşma bulunamadı.'; end if;
  select * into r from oyun.hayir_toren where id = s.toren_id;
  if oyun.hayir_toren_durum(r) <> 'canli' then raise exception 'Tepkiler yalnız tören sırasında verilir.'; end if;
  insert into oyun.hayir_toren_katilim (toren_id, user_id, protokol, zaman) values (r.id, p.id, false, oyun.simdi()) on conflict do nothing;
  select tur into eski from oyun.hayir_toren_tepki where soz_id = s.id and user_id = p.id;
  if eski = p_tur then delete from oyun.hayir_toren_tepki where soz_id = s.id and user_id = p.id;
  else insert into oyun.hayir_toren_tepki (soz_id, user_id, tur) values (s.id, p.id, p_tur) on conflict (soz_id, user_id) do update set tur = excluded.tur;
  end if;
  return public.hayir_toren(r.id);
end $$;

-- RPC: kurdele kes (bağışçı; başladıktan 5 dk sonra)
create or replace function public.hayir_toren_kurdele(p_toren bigint)
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); r oyun.hayir_toren; e oyun.hayir_eser; t timestamptz := oyun.simdi();
begin
  select * into r from oyun.hayir_toren where id = p_toren for update;
  if r.id is null then raise exception 'Tören bulunamadı.'; end if;
  select * into e from oyun.hayir_eser where id = r.eser_id;
  if e.user_id is distinct from p.id then raise exception 'Kurdeleyi yalnız bağışçı keser.'; end if;
  if oyun.hayir_toren_durum(r) <> 'canli' then raise exception 'Kurdele yalnız tören sırasında kesilir.'; end if;
  if t < r.bas + interval '5 minutes' then raise exception 'Kurdele, tören başladıktan 5 dakika sonra kesilebilir; önce konuşmalar yapılsın.'; end if;
  update oyun.hayir_toren set kurdele_at = t where id = r.id;
  perform oyun.hayir_toren_kapat(r.id, t);
  perform oyun.bildir(k.user_id, format('✂️ %s açıldı: kurdele kesildi. Katıldığın için teşekkürler.', e.ad), t)
    from oyun.hayir_toren_katilim k where k.toren_id = r.id and k.user_id <> p.id;
  return public.hayir_toren(r.id);
end $$;

-- RPC: saati değiştir (bağışçı, bir kez, tören başlamadan)
create or replace function public.hayir_toren_zaman(p_toren bigint, p_bas timestamptz)
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); r oyun.hayir_toren; e oyun.hayir_eser; t timestamptz := oyun.simdi(); b timestamptz;
begin
  select * into r from oyun.hayir_toren where id = p_toren for update;
  if r.id is null then raise exception 'Tören bulunamadı.'; end if;
  select * into e from oyun.hayir_eser where id = r.eser_id;
  if e.user_id is distinct from p.id then raise exception 'Tören saatini yalnız bağışçı belirler.'; end if;
  if oyun.hayir_toren_durum(r) <> 'plan' then raise exception 'Tören başladı; saat değiştirilemez.'; end if;
  if r.zaman_degisti then raise exception 'Tören saatini yalnız bir kez değiştirebilirsin.'; end if;
  b := date_trunc('minute', p_bas) - make_interval(mins => (extract(minute from p_bas)::int % 15));
  if b < t + interval '1 hour' or b > t + interval '7 days' then raise exception 'Tören en erken 1 saat, en geç 7 gün sonraya planlanabilir.'; end if;
  update oyun.hayir_toren set bas = b, bit = b + interval '45 minutes', zaman_degisti = true where id = r.id;
  perform oyun.ajans_yayinla('hayir_toren_saat:' || r.id, 'yerel', 'Açılış töreninin saati değişti: ' || e.ad,
    e.ad || ' açılış töreninin yeni tarihi: ' || oyun.hayir_saat_yaz(b) || '.', null, 35, null, r.il_id, t);
  perform oyun.bildir(k.user_id, format('🎀 %s açılış töreninin saati değişti: %s.', e.ad, oyun.hayir_saat_yaz(b)), t)
    from oyun.hayir_toren_katilim k where k.toren_id = r.id and k.user_id <> p.id;
  return public.hayir_toren(r.id);
end $$;

-- RPC: protokole davet (bağışçı, en çok 5)
create or replace function public.hayir_toren_davet(p_toren bigint, p_kad text)
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); r oyun.hayir_toren; e oyun.hayir_eser; h oyun.profiller; t timestamptz := oyun.simdi();
begin
  select * into r from oyun.hayir_toren where id = p_toren for update;
  if r.id is null then raise exception 'Tören bulunamadı.'; end if;
  select * into e from oyun.hayir_eser where id = r.eser_id;
  if e.user_id is distinct from p.id then raise exception 'Protokole yalnız bağışçı davet eder.'; end if;
  if oyun.hayir_toren_durum(r) = 'bitti' then raise exception 'Bu tören sona erdi.'; end if;
  select * into h from oyun.profiller where lower(kad) = lower(btrim(coalesce(p_kad, ''))) and not yasakli;
  if h.id is null then raise exception 'Oyuncu bulunamadı.'; end if;
  if h.id = p.id then raise exception 'Kendini davet edemezsin; sen zaten protokolün başındasın.'; end if;
  if oyun.engelli(h.id, p.id) then raise exception 'Bu oyuncu seni engelledi.'; end if;
  if (select count(*) from oyun.hayir_toren_davet where toren_id = r.id) >= 5 then raise exception 'Protokole en çok 5 kişi davet edebilirsin.'; end if;
  insert into oyun.hayir_toren_davet (toren_id, user_id, zaman) values (r.id, h.id, t) on conflict do nothing;
  if not found then raise exception 'Bu oyuncu zaten davetli.'; end if;
  perform oyun.bildir(h.id, format('🎀 %s seni %s açılış töreninde protokole davet etti (%s). Hayır Eserleri › Açılış törenleri.', oyun.hayir_gorunen(p.id), e.ad, oyun.hayir_saat_yaz(r.bas)), t);
  return public.hayir_toren(r.id);
end $$;

-- RPC: moderatör konuşmayı gizler
create or replace function public.hayir_toren_gizle(p_soz bigint)
returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); s oyun.hayir_toren_soz;
begin
  if p.id is null or not oyun.yetkili(p.id, 'sohbet_tum') then raise exception 'Bu işlem için yetkin yok.'; end if;
  update oyun.hayir_toren_soz set gizli = true where id = p_soz returning * into s;
  if s.id is null then raise exception 'Konuşma bulunamadı.'; end if;
  return public.hayir_toren(s.toren_id);
end $$;

-- ---------------------------------------------------------------------
-- Zamanlayıcı: başlayan törende katılımcılara ve protokole haber, biten törende kapanış
-- ---------------------------------------------------------------------
create or replace function oyun.hayir_toren_tick() returns int
language plpgsql security definer set search_path = '' as $$
declare r oyun.hayir_toren; e oyun.hayir_eser; t timestamptz := oyun.simdi(); n int := 0; u uuid;
begin
  for r in select * from oyun.hayir_toren where kapanis_at is null and not basladi_bildirim and bas <= t and bit > t and kurdele_at is null
           order by bas limit 20 for update skip locked loop
    select * into e from oyun.hayir_eser where id = r.eser_id;
    for u in select k.user_id from oyun.hayir_toren_katilim k where k.toren_id = r.id
             union select x from oyun.hayir_protokol_kisiler(r.il_id) x
             union select d.user_id from oyun.hayir_toren_davet d where d.toren_id = r.id
             union select e.user_id loop
      perform oyun.bildir(u, format('🎀 %s açılış töreni başladı. Hayır Eserleri › Açılış törenleri.', e.ad), t);
    end loop;
    update oyun.hayir_toren set basladi_bildirim = true where id = r.id;
    n := n + 1;
  end loop;
  for r in select * from oyun.hayir_toren where kapanis_at is null and (kurdele_at is not null or bit <= t) order by bit limit 20 loop
    perform oyun.hayir_toren_kapat(r.id, t);
    n := n + 1;
  end loop;
  return n;
end $$;

do $cron$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    if not exists (select 1 from cron.job where jobname = 'hayir-toren') then
      perform cron.schedule('hayir-toren', '* * * * *', 'select oyun.hayir_toren_tick()');
    end if;
  end if;
end $cron$;

-- ---------------------------------------------------------------------
-- Eser açılınca tören planlansın; il ve eser ekranları tören bilgisini taşısın
-- ---------------------------------------------------------------------
do $yama$
declare d text;
begin
  d := pg_get_functiondef('oyun.hayir_eser_ac(smallint,text,uuid,numeric,bigint,timestamptz)'::regprocedure);
  if position('hayir_toren_olustur' in d) = 0 then
    if position(E'  return v_id;\nend' in d) = 0 then raise exception 'hayir_eser_ac: yama noktası bulunamadı'; end if;
    d := replace(d, E'  return v_id;\nend', E'  perform oyun.hayir_toren_olustur(v_id, t);\n  return v_id;\nend');
    execute d;
  end if;
  d := pg_get_functiondef('public.hayir_il(integer)'::regprocedure);
  if position('hayir_toren' in d) = 0 then
    if position(E'    ''bel'', bel,' in d) = 0 then raise exception 'hayir_il: yama noktası bulunamadı'; end if;
    d := replace(d, E'    ''bel'', bel,', E'    ''torenler'', coalesce((select jsonb_agg(jsonb_build_object(''id'', r.id, ''bas'', r.bas, ''bit'', r.bit, ''durum'', oyun.hayir_toren_durum(r), ''eser'', e.ad) order by r.bas)\n               from oyun.hayir_toren r join oyun.hayir_eser e on e.id = r.eser_id where r.il_id = il and r.kapanis_at is null and r.kurdele_at is null and r.bit > oyun.simdi()), ''[]''::jsonb),\n    ''bel'', bel,');
    execute d;
  end if;
  d := pg_get_functiondef('public.hayir_eser_detay(bigint)'::regprocedure);
  if position('hayir_toren' in d) = 0 then
    if position(E'''il_sira'', e.il_sira,' in d) = 0 then raise exception 'hayir_eser_detay: yama noktası bulunamadı'; end if;
    d := replace(d, E'''il_sira'', e.il_sira,', E'''toren'', (select jsonb_build_object(''id'', r.id, ''bas'', r.bas, ''durum'', oyun.hayir_toren_durum(r)) from oyun.hayir_toren r where r.eser_id = e.id),\n    ''il_sira'', e.il_sira,');
    execute d;
  end if;
end $yama$;

-- Önceden açılmış eserlere de tören (varsa)
select oyun.hayir_toren_olustur(e.id, oyun.simdi()) from oyun.hayir_eser e where not exists (select 1 from oyun.hayir_toren r where r.eser_id = e.id);

revoke all on function public.hayir_toren(bigint) from public, anon;
revoke all on function public.hayir_torenler() from public, anon;
revoke all on function public.hayir_toren_katil(bigint, boolean) from public, anon;
revoke all on function public.hayir_toren_konus(bigint, text) from public, anon;
revoke all on function public.hayir_toren_tepki(bigint, text) from public, anon;
revoke all on function public.hayir_toren_kurdele(bigint) from public, anon;
revoke all on function public.hayir_toren_zaman(bigint, timestamptz) from public, anon;
revoke all on function public.hayir_toren_davet(bigint, text) from public, anon;
revoke all on function public.hayir_toren_gizle(bigint) from public, anon;
grant execute on function public.hayir_toren(bigint) to authenticated;
grant execute on function public.hayir_torenler() to authenticated;
grant execute on function public.hayir_toren_katil(bigint, boolean) to authenticated;
grant execute on function public.hayir_toren_konus(bigint, text) to authenticated;
grant execute on function public.hayir_toren_tepki(bigint, text) to authenticated;
grant execute on function public.hayir_toren_kurdele(bigint) to authenticated;
grant execute on function public.hayir_toren_zaman(bigint, timestamptz) to authenticated;
grant execute on function public.hayir_toren_davet(bigint, text) to authenticated;
grant execute on function public.hayir_toren_gizle(bigint) to authenticated;
