-- 02.12.2026 · YENİ OYUNCUYU TUTMA PAKETİ (yalnız sunucu; mevcut telefon uygulamasıyla hemen çalışır)
-- Ölçüm (22–30.11 kayıtları, 1.523 hesap): %55 yalnız 1 gün oynadı. İlk 24 saatte kalanlarla bırakanlar:
--   mesajına yanıt/tepki aldı %47 / %11 · özel mesaj yazdı %59 / %10 · ek iş ücretini aldı %44 / %4 (başlayan %59 / %39)
--   davetle gelenlerin %76'sı 3+ gün kaldı (davetsiz %30) · il kahvesindeki ilk selamın yarısına 30 dk kimse yazmadı.
-- Paket:
--   1) Karşılama: yeni oyuncunun (hesabı ≤ 72 saat) ilk sohbet mesajı genel sohbette (ya da yazdığı kanalda) duyurulur;
--      mesajını yanıtlayan ya da ona özel mesaj atan ilk 3 deneyimli oyuncu +0,5 kıdem alır (kişi başı günde en çok 2 kıdem).
--      Yeni oyuncuya "X sana hoş geldin dedi" bildirimi gider. Aynı cihazdan karşılama sayılmaz.
--   2) İlk adımlardaki selam artık genel sohbette de sayılır (il kahvesi ve parti sohbeti de geçerli); oy için başlangıç görevi de aynı.
--   3) Ek iş: yeni hesabın ilk ek işi en çok 10 dakika; ilk 72 saatte başlanan ek işlerin ücreti süre dolunca kendiliğinden yatar.
--   4) Dönüş ödülü: bu paketten sonra açılan hesaba 2. gün 3.000 ₺ + 1 kıdem, 3. gün 5.000 ₺ + 1 kıdem; ilk gün bildirimle haber verilir
--      (davet ödülü de aynı bildirimde anlatılır).
-- Ayarlar tek satırda: oyun.yeni_oyuncu_ayar (aktif=false hepsini kapatır). Oyuncu verisine dokunmaz; yeniden çalıştırılabilir.

create table if not exists oyun.yeni_oyuncu_ayar (
  id boolean primary key default true check (id),
  aktif boolean not null default true,
  bas timestamptz not null default now(),
  karsilama_aktif boolean not null default true,
  karsilama_kisi integer not null default 3,
  karsilama_saat integer not null default 24,
  karsilayan_min_gun integer not null default 3,
  ekis_otomatik_saat integer not null default 72,
  ilk_ekis_dk integer not null default 10,
  donus2 numeric not null default 3000,
  donus3 numeric not null default 5000
);
insert into oyun.yeni_oyuncu_ayar (id) values (true) on conflict (id) do nothing;
alter table oyun.yeni_oyuncu_ayar enable row level security;

insert into oyun.kidem_kaynak (kod, ad, puan, gunluk_tavan, sira) values
  ('karsilama', 'Yeni oyuncuya hoş geldin demek', 0.5, 2, 40),
  ('donus', 'İlk günlerde oyuna geri dönmek', 1, 1, 41)
on conflict (kod) do nothing;

create table if not exists oyun.karsilama (
  user_id uuid primary key references oyun.profiller(id) on delete cascade,
  ilk_mesaj bigint,
  kanal text,
  zaman timestamptz not null,
  odul integer not null default 0
);
create table if not exists oyun.karsilama_odul (
  yeni uuid not null references oyun.profiller(id) on delete cascade,
  karsilayan uuid not null references oyun.profiller(id) on delete cascade,
  zaman timestamptz not null default now(),
  yol text,
  primary key (yeni, karsilayan)
);
alter table oyun.karsilama enable row level security;
alter table oyun.karsilama_odul enable row level security;

/* ---------- 1) Karşılama ---------- */
create or replace function oyun.karsilama_odul_ver(p_yeni uuid, p_kars uuid, p_yol text, t timestamptz)
returns boolean language plpgsql security definer set search_path to '' as $$
declare a oyun.yeni_oyuncu_ayar; k oyun.karsilama; kp oyun.profiller; ad text;
begin
  select * into a from oyun.yeni_oyuncu_ayar where id;
  if not coalesce(a.aktif and a.karsilama_aktif, false) or p_yeni = p_kars then return false; end if;
  select * into k from oyun.karsilama where user_id = p_yeni for update;
  if k.user_id is null or t > k.zaman + make_interval(hours => a.karsilama_saat) or k.odul >= a.karsilama_kisi then return false; end if;
  select * into kp from oyun.profiller where id = p_kars;
  if kp.id is null or kp.yasakli or kp.olusturma > t - make_interval(days => a.karsilayan_min_gun) then return false; end if;
  if exists (select 1 from oyun.oturumlar o1 join oyun.oturumlar o2 on o2.cihaz = o1.cihaz
             where o1.user_id = p_yeni and o2.user_id = p_kars and o1.cihaz is not null) then return false; end if;
  insert into oyun.karsilama_odul (yeni, karsilayan, zaman, yol) values (p_yeni, p_kars, t, p_yol) on conflict do nothing;
  if not found then return false; end if;
  update oyun.karsilama set odul = odul + 1 where user_id = p_yeni;
  perform oyun.kidem_ekle(p_kars, 'karsilama');
  ad := coalesce(nullif(btrim(kp.ad_soyad), ''), kp.kad);
  perform oyun.bildir(p_yeni, format('%s sana hoş geldin dedi%s. Sohbete dön, bir cevap yaz!', ad,
    case when p_yol = 'yanit' then ' (mesajını yanıtladı)' else ' (sana özel mesaj attı)' end), t);
  perform oyun.bildir(p_kars, 'Yeni bir oyuncuyu karşıladın: +0,5 kıdem. Teşekkürler!', t);
  return true;
end $$;
revoke all on function oyun.karsilama_odul_ver(uuid, uuid, text, timestamptz) from public;

create or replace function oyun.karsilama_mesaj_tg()
returns trigger language plpgsql security definer set search_path to '' as $$
declare a oyun.yeni_oyuncu_ayar; p oyun.profiller; ad text; il text; hedef uuid; alinti text;
begin
  if coalesce(new.gorevli, false) or coalesce(new.gizli, false) or new.user_id is null then return null; end if;
  if not (new.kanal = 'genel' or new.kanal like 'il:%' or new.kanal like 'parti:%') then return null; end if;
  select * into a from oyun.yeni_oyuncu_ayar where id;
  if not coalesce(a.aktif and a.karsilama_aktif, false) then return null; end if;
  begin
    -- Yeni oyuncunun ilk sohbet mesajı: bir kez duyurulur
    select * into p from oyun.profiller where id = new.user_id;
    if p.id is not null and p.olusturma > new.zaman - interval '72 hours' and not coalesce(p.yonetici, false) and not p.yasakli then
      insert into oyun.karsilama (user_id, ilk_mesaj, kanal, zaman) values (p.id, new.id, new.kanal, new.zaman) on conflict do nothing;
      if found then
        ad := coalesce(nullif(btrim(p.ad_soyad), ''), p.kad);
        select i.ad into il from oyun.iller i where i.id = p.il_id;
        alinti := left(regexp_replace(coalesce(new.metin, ''), '\s+', ' ', 'g'), 70);
        if new.kanal = 'genel' then
          perform oyun.canlilik_mesaj('genel', format('👋 %s (%s) oyuna yeni katıldı ve ilk mesajını yazdı: “%s”. Mesajını yanıtlayarak ya da özel mesajla hoş geldin diyen ilk %s kişi +0,5 kıdem kazanır.',
            ad, coalesce(il, 'Türkiye'), alinti, a.karsilama_kisi));
        else
          perform oyun.canlilik_mesaj(new.kanal, format('👋 %s aramıza yeni katıldı. Mesajını yanıtlayarak ya da özel mesajla hoş geldin diyen ilk %s kişi +0,5 kıdem kazanır.',
            ad, a.karsilama_kisi));
        end if;
      end if;
    end if;
    -- Karşılama: yeni oyuncunun mesajına yanıt
    if new.yanit_id is not null then
      select m.user_id into hedef from oyun.mesajlar m where m.id = new.yanit_id;
      if hedef is not null and hedef <> new.user_id and exists (select 1 from oyun.karsilama k where k.user_id = hedef) then
        perform oyun.karsilama_odul_ver(hedef, new.user_id, 'yanit', new.zaman);
      end if;
    end if;
  exception when others then
    raise warning 'karsilama_mesaj: %', sqlerrm;
  end;
  return null;
end $$;
drop trigger if exists zz_karsilama on oyun.mesajlar;
create trigger zz_karsilama after insert on oyun.mesajlar for each row execute function oyun.karsilama_mesaj_tg();

create or replace function oyun.karsilama_ozel_tg()
returns trigger language plpgsql security definer set search_path to '' as $$
begin
  if new.gonderen is null or new.alici is null or coalesce(new.gizli, false) then return null; end if;
  if not exists (select 1 from oyun.karsilama k where k.user_id = new.alici) then return null; end if;
  begin
    perform oyun.karsilama_odul_ver(new.alici, new.gonderen, 'ozel', new.zaman);
  exception when others then
    raise warning 'karsilama_ozel: %', sqlerrm;
  end;
  return null;
end $$;
drop trigger if exists zz_karsilama on oyun.ozel;
create trigger zz_karsilama after insert on oyun.ozel for each row execute function oyun.karsilama_ozel_tg();

/* ---------- 2) İlk selam: genel sohbet, il kahvesi ya da parti sohbeti ---------- */
create or replace function oyun.ilk_uc_gorev(p oyun.profiller)
returns jsonb language sql stable set search_path to '' as $$
 select jsonb_build_object(
  'gerekli', p.olusturma >= (select ilk_gorev_oy_bas from oyun.ayarlar where id = 1),
  'maas', exists (select 1 from oyun.hesap_hareket h where h.user_id = p.id and h.tur = 'maas'),
  'kimlik', exists (select 1 from oyun.oyuncu_kimlik k where k.user_id = p.id and k.avatar is not null and nullif(btrim(coalesce(k.biyografi, '')), '') is not null),
  'kahve', exists (select 1 from oyun.mesajlar m where m.user_id = p.id and (m.kanal like 'il:%' or m.kanal = 'genel' or m.kanal like 'parti:%')))
$$;

create or replace function oyun.ilk_uc_gorev_engel(p oyun.profiller)
returns text language plpgsql stable set search_path to '' as $$
declare d jsonb := oyun.ilk_uc_gorev(p); eksik text[] := '{}';
begin
 if not (d->>'gerekli')::boolean then return null; end if;
 if not (d->>'maas')::boolean then eksik := array_append(eksik, 'ilk maaşını toplamak'); end if;
 if not (d->>'kimlik')::boolean then eksik := array_append(eksik, 'portre ve biyografi hazırlamak'); end if;
 if not (d->>'kahve')::boolean then eksik := array_append(eksik, 'sohbete (genel sohbet ya da il kahvesi) bir mesaj yazmak'); end if;
 if cardinality(eksik) > 0 then return 'İlk oy için 3 başlangıç görevini tamamla: ' || array_to_string(eksik, ', ') || '.'; end if;
 return null;
end $$;

/* ---------- 3) Ek iş: ilk iş kısa, ilk 72 saatte ücret kendiliğinden ---------- */
create or replace function oyun.yeni_ilk_ekis(u uuid)
returns boolean language sql stable security definer set search_path to '' as $$
  select coalesce((select a.aktif and a.ilk_ekis_dk > 0 from oyun.yeni_oyuncu_ayar a where a.id), false)
     and exists (select 1 from oyun.profiller p where p.id = u and p.olusturma > now() - interval '72 hours')
     and not exists (select 1 from oyun.ek_is_kayit k where k.user_id = u)
$$;

select oyun._yama('public.ek_is_baslat(text)',
  'v_ucret := c.asgari_ucret + floor(random() * (c.azami_ucret - c.asgari_ucret + 1))::int;',
  '/*yo_ilk_ekis*/ if oyun.yeni_ilk_ekis(p.id) then c.sure_dakika := least(c.sure_dakika, (select a.ilk_ekis_dk from oyun.yeni_oyuncu_ayar a where a.id)); end if;
  v_ucret := c.asgari_ucret + floor(random() * (c.azami_ucret - c.asgari_ucret + 1))::int;',
  '/*yo_ilk_ekis*/', true);

create or replace function oyun.yeni_ekis_otomatik_tick()
returns integer language plpgsql security definer set search_path to '' as $$
declare a oyun.yeni_oyuncu_ayar; r record; n integer := 0; t timestamptz := now(); o jsonb;
begin
  select * into a from oyun.yeni_oyuncu_ayar where id;
  if not coalesce(a.aktif, false) or a.ekis_otomatik_saat <= 0 then return 0; end if;
  for r in
    select k.id, k.user_id from oyun.ek_is_kayit k join oyun.profiller p on p.id = k.user_id
    where k.odendi_at is null and k.bitis <= t and k.baslama > t - interval '5 days'
      and k.baslama < p.olusturma + make_interval(hours => a.ekis_otomatik_saat) and k.baslama >= a.bas and not p.yasakli
    order by k.bitis limit 500
  loop
    begin
      o := oyun.ek_is_ode(r.user_id, r.id, t);
      perform oyun.bildir(r.user_id, format('Ek işin bitti: %s ₺ cüzdanına kendiliğinden yattı (ilk günlerine özel). Günde 5 ek iş hakkın var; yenisine başlayabilirsin.',
        oyun.tl((o->>'ucret')::numeric)), t);
      n := n + 1;
    exception when others then null;
    end;
  end loop;
  return n;
end $$;
revoke all on function oyun.yeni_ekis_otomatik_tick() from public;

insert into oyun.zamanlayici_adim (adim, komut, periyot_dk, ofset_dk, sira, aktif)
values ('yeni_oyuncu_ekis', 'select oyun.yeni_ekis_otomatik_tick()', 2, 1, 200, true)
on conflict (adim) do update set komut = excluded.komut, aktif = true;

/* ---------- 4) Dönüş ödülü ve ilk gün bilgisi ---------- */
create or replace function oyun.yeni_donus_tg()
returns trigger language plpgsql security definer set search_path to '' as $$
declare a oyun.yeni_oyuncu_ayar; p oyun.profiller; n integer; tutar numeric; t timestamptz := oyun.simdi();
begin
  select * into a from oyun.yeni_oyuncu_ayar where id;
  if not coalesce(a.aktif, false) then return null; end if;
  select * into p from oyun.profiller where id = new.user_id;
  if p.id is null or p.yasakli or p.olusturma < a.bas or p.olusturma < t - interval '10 days' then return null; end if;
  select count(*) into n from oyun.oyuncu_aktif_gun where user_id = new.user_id;
  if n = 2 then tutar := a.donus2; elsif n = 3 then tutar := a.donus3; else return null; end if;
  begin
    if tutar > 0 then perform oyun.para_islem(p.id, tutar, 'hibe', format('Tekrar hoş geldin ödülü (%s. gün)', n), t); end if;
    perform oyun.kidem_ekle(p.id, 'donus');
    perform oyun.bildir(p.id, case when n = 2
      then format('Tekrar hoş geldin! 2. gün ödülün %s ₺ + 1 kıdem cüzdanına yattı. Yarın da gelirsen %s ₺ + 1 kıdem daha seni bekliyor.', oyun.tl(tutar), oyun.tl(a.donus3))
      else format('3. gün ödülün %s ₺ + 1 kıdem cüzdanına yattı. Artık oyunun içindesin; seçim takvimini Gündem''deki Sandık''tan takip et.', oyun.tl(tutar)) end, t);
  exception when others then
    raise warning 'yeni_donus: %', sqlerrm;
  end;
  return null;
end $$;
drop trigger if exists zz_yeni_donus on oyun.oyuncu_aktif_gun;
create trigger zz_yeni_donus after insert on oyun.oyuncu_aktif_gun for each row execute function oyun.yeni_donus_tg();

create or replace function oyun.yeni_oyuncu_bilgi_tg()
returns trigger language plpgsql security definer set search_path to '' as $$
declare a oyun.yeni_oyuncu_ayar; d oyun.davet_ayar; t timestamptz := oyun.simdi();
begin
  select * into a from oyun.yeni_oyuncu_ayar where id;
  if not coalesce(a.aktif, false) then return null; end if;
  begin
    select * into d from oyun.davet_ayar limit 1;
    if a.donus2 > 0 then
      perform oyun.bildir(new.id, format('Yarın tekrar gel: %s ₺ + 1 kıdem seni bekliyor, ertesi gün %s ₺ + 1 kıdem daha. İlk günlerinde ek işlerinin ücreti de kendiliğinden yatar.',
        oyun.tl(a.donus2), oyun.tl(a.donus3)), t + interval '1 second');
    end if;
    if coalesce(d.aktif, false) then
      perform oyun.bildir(new.id, format('Arkadaşlarınla oyna: davet ettiğin biri oyunda aktif olunca sana %s ₺, ona %s ₺. Davet kodun Profilim › Arkadaşını davet et''te.',
        oyun.tl(d.odul_eden), oyun.tl(d.odul_edilen)), t + interval '2 seconds');
    end if;
  exception when others then
    raise warning 'yeni_oyuncu_bilgi: %', sqlerrm;
  end;
  return null;
end $$;
drop trigger if exists zz_yeni_oyuncu_bilgi on oyun.profiller;
create trigger zz_yeni_oyuncu_bilgi after insert on oyun.profiller for each row execute function oyun.yeni_oyuncu_bilgi_tg();

/* ---------- İlk adımlar: selam adımı ve dönüş bilgisi ---------- */
select oyun._yama('oyun.rehber_durum(oyun.profiller,timestamp with time zone)',
  $a$'kod','sohbet','ad','İl kahvesinde kendini tanıt'$a$,
  $b$'kod','sohbet','ad','Sohbette kendini tanıt' /*yo_sohbet*/$b$,
  '/*yo_sohbet*/', true);
select oyun._yama('oyun.rehber_durum(oyun.profiller,timestamp with time zone)',
  $a$'Nerede: alt menüde Sohbet › İl kahvesi. Bir selam yaz; ilindeki oyuncularla tanış. İlk oy hakkı için son başlangıç görevi.'$a$,
  $b$'Nerede: alt menüde Sohbet › Türkiye (genel sohbet). Bir selam yaz; oyuncular seni karşılar. İl kahvesi ya da parti sohbeti de sayılır. İlk oy hakkı için başlangıç görevi.' /*yo_sohbet2*/$b$,
  '/*yo_sohbet2*/', true);
select oyun._yama('oyun.rehber_durum(oyun.profiller,timestamp with time zone)',
  $a$'Nerede: Gündem''de kumbaranın altındaki Ek İşler. Bir iş seç ve başlat; süre dolunca aynı ekrana dönüp ücretini al (almadan para gelmez). Günde 5 hak, 00.00''da yenilenir.'$a$,
  $b$'Nerede: Gündem''de kumbaranın altındaki Ek İşler. Bir iş seç ve başlat. İlk işin 10 dakika sürer; ilk 3 gününde ücretler süre dolunca kendiliğinden yatar. Günde 5 hak, 00.00''da yenilenir.' /*yo_ekis*/$b$,
  '/*yo_ekis*/', true);

select oyun._yama('public.ilk_adimlar()',
  $a$'katilim', p.olusturma,$a$,
  $b$'katilim', p.olusturma, /*yo_donus*/ 'donus', (select case when a.aktif and p.olusturma >= a.bas then jsonb_build_object(
      'gun', (select count(*) from oyun.oyuncu_aktif_gun g where g.user_id = p.id), 'gun2', a.donus2, 'gun3', a.donus3) end from oyun.yeni_oyuncu_ayar a where a.id),$b$,
  '/*yo_donus*/', true);
