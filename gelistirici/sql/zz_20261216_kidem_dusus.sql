-- 16.12.2026 · KIDEM DÜŞÜŞÜ: CEZALAR KIDEMİ DÜŞÜRÜR (Ercan: "Devreye al")
-- Kıdem ödüllerle artıyordu; artık kesinleşen cezalarla da düşer. Düşüş oyuncunun o anki kıdem puanının yüzdesidir.
--   · Kuralları oyun.kidem_ceza_tur tutar (oran yönetici tarafından değiştirilebilir: public.yk_kidem_ceza_oran).
--   · Tekrar eden: son 30 günde (iade edilmemiş) 1 ceza varsa 1,5 kat, 2+ ceza varsa 2 kat.
--   · Tek cezada en fazla bir statü basamağı düşülür (örn. Saygın Vatandaş'tan en çok Vatandaş eşiğine iner).
--   · Elindeki şirket/parti/makam alınmaz; yalnız yeni kuruluş/adaylık hakkı kıdem yeniden yükselene kadar kapanır (statu_kontrol zaten böyle).
--   · Oyun yöneticisi (profiller.yonetici) muaf. Hesap kapatma (yedek/mükerrer hesap) gerekçeli engellerde düşüş yok.
--   · Her düşüş oyuncuya bildirimle gider; kayıt oyun.kidem_ceza'da (yalnız oyuncunun kendisi, moderatörler ve yönetici görür).
--   · Mahkeme kararı istinafta bozulur / MASAK işlemi geri alınır / Meclis disiplin cezası geri alınırsa düşen kıdem iade edilir.
-- Kancalar (tetikleyici; mevcut işlevlere dokunulmaz, hata olursa asıl işlem durmaz):
--   mod_kisit (susturma tekrarı, uzaklaştırma, uzun/kalıcı engel) · adliye_davalar (kesinleşen mahkûmiyet) · masak (el koyma, ihtar)
--   gk_disiplin (Meclis kınama, geçici çıkarma) · pdk_dosya (kesinleşen partiden ihraç) · krediler (kanuni takibe düşen kredi)

create table if not exists oyun.kidem_ceza_tur (
  kod text primary key,
  ad text not null,
  oran numeric not null default 0,
  grup text not null default 'diger',
  aciklama text,
  sira int not null default 100,
  aktif boolean not null default true
);
alter table oyun.kidem_ceza_tur enable row level security;

create table if not exists oyun.kidem_ceza (
  id bigserial primary key,
  user_id uuid not null,
  kod text not null,
  ref text not null,
  oran numeric not null default 0,
  katsayi numeric not null default 1,
  kidem_once numeric not null default 0,
  dusen numeric not null default 0,
  gerekce text,
  zaman timestamptz not null default now(),
  iade_at timestamptz,
  iade_not text
);
create unique index if not exists kidem_ceza_ref on oyun.kidem_ceza(ref);
create index if not exists kidem_ceza_user on oyun.kidem_ceza(user_id, zaman desc);
alter table oyun.kidem_ceza enable row level security;

insert into oyun.kidem_ceza_tur(kod, ad, oran, grup, aciklama, sira) values
  ('sohbet_tekrar',      'Aynı hafta 3. ve sonraki sohbet susturması',            2,  'Sohbet ve içerik', 'İlk iki susturma kıdem düşürmez; 7 gün içindeki 3. susturmadan itibaren her susturmada.', 10),
  ('uzaklastirma',       'Saatlik/günlük uzaklaştırma (24 saate kadar engel)',    5,  'Sohbet ve içerik', null, 11),
  ('agir_ihlal',         'Ağır ihlal: bölücü içerik, ağır hakaret, tehdit (24 saatten uzun ya da kalıcı engel)', 10, 'Sohbet ve içerik', 'Yedek/mükerrer hesap kapatmaları sayılmaz.', 12),
  ('mahkeme_hafif',      'Mahkûmiyet: uyarı ya da 1 saat susturma',                3,  'Mahkeme', 'Karar kesinleşince (istinaf bitince) uygulanır.', 20),
  ('mahkeme_orta',       'Mahkûmiyet: 1 gün susturma ya da 10.000 ₺ para cezası', 5,  'Mahkeme', null, 21),
  ('mahkeme_agir',       'Mahkûmiyet: 1 hafta susturma ya da 50.000 ₺ / belirlenen tutarda para cezası', 7, 'Mahkeme', null, 22),
  ('mahkeme_en_agir',    'Mahkûmiyet: adaylık yasağı, vekilliğin düşürülmesi, müsadere', 10, 'Mahkeme', null, 23),
  ('mahkeme_yolsuzluk',  'Yolsuzluk ya da dolandırıcılıktan mahkûmiyet (en az)',  10, 'Mahkeme', null, 24),
  ('mahkeme_rusvet',     'Rüşvetten mahkûmiyet (makam/oy pazarlığı, seçim şaibesi)', 15, 'Seçim şaibesi', 'En ağır kategori: seçimler oyunun kalbi.', 30),
  ('masak_el',           'MASAK el koyması (haksız kazanç, besleme hesap, açık kullanma)', 10, 'MASAK', 'MASAK işlemi geri alır ya da parayı iade ederse kıdem de geri verilir.', 40),
  ('masak_ihtar',        'MASAK ihtarı',                                           3,  'MASAK', null, 41),
  ('meclis_kinama',      'Meclis''te kınama cezası',                               2,  'Meclis', 'Uyarma cezası kıdem düşürmez.', 50),
  ('meclis_cikarma',     'Meclis''ten geçici çıkarma',                             4,  'Meclis', null, 51),
  ('parti_ihrac',        'Partiden ihraç (Disiplin Kurulu, itiraz reddedildikten sonra)', 5, 'Parti', 'Kendi isteğiyle partiden ayrılmak ceza değildir.', 60),
  ('kredi_takip',        'Banka kredisini ödemeyip kanuni takibe düşmek',          3,  'Banka', null, 70)
on conflict (kod) do update set ad = excluded.ad, grup = excluded.grup, aciklama = excluded.aciklama, sira = excluded.sira;

create or replace function oyun.kidem_sayi(n numeric)
returns text language sql immutable set search_path to '' as $$
  select regexp_replace(replace(trim(to_char(round(coalesce(n, 0), 1), 'FM999999990.0')), '.', ','), ',0$', '')
$$;

-- Asıl düşüş. ref aynı olay için tektir (aynı ceza iki kez uygulanmaz). Dönen: düşen kıdem.
create or replace function oyun.kidem_cezalandir(u uuid, p_kod text, p_ref text, p_gerekce text default null)
returns numeric language plpgsql security definer set search_path to '' as $$
declare k oyun.kidem_ceza_tur; t timestamptz := oyun.simdi(); n int; kat numeric; puan numeric; b int;
  taban numeric; dus numeric; c numeric;
begin
  if u is null or p_ref is null then return 0; end if;
  select * into k from oyun.kidem_ceza_tur where kod = p_kod;
  if k.kod is null or not k.aktif or k.oran <= 0 then return 0; end if;
  if exists (select 1 from oyun.kidem_ceza where ref = p_ref) then return 0; end if;
  if not exists (select 1 from oyun.profiller where id = u) then return 0; end if;
  if coalesce((select yonetici from oyun.profiller where id = u), false) then return 0; end if;
  perform oyun.cuzdanim(u);
  select count(*) into n from oyun.kidem_ceza where user_id = u and iade_at is null and zaman > t - interval '30 days';
  kat := case when n = 0 then 1 when n = 1 then 1.5 else 2 end;
  puan := oyun.kidem_puani(u);
  b := oyun.statu_basamak(puan);
  taban := oyun.statu_esik(greatest(b - 1, 0));
  select kidem into c from oyun.cuzdan where user_id = u for update;
  dus := round(puan * k.oran * kat / 100, 1);
  dus := least(dus, greatest(puan - taban, 0), greatest(coalesce(c, 0), 0));
  dus := greatest(round(dus, 1), 0);
  insert into oyun.kidem_ceza(user_id, kod, ref, oran, katsayi, kidem_once, dusen, gerekce, zaman)
  values (u, p_kod, p_ref, k.oran, kat, puan, dus, left(p_gerekce, 500), t)
  on conflict (ref) do nothing;
  if not found then return 0; end if;
  if dus > 0 then
    update oyun.cuzdan set kidem = greatest(0, kidem - dus) where user_id = u;
  end if;
  perform oyun.bildir(u, '📉 Kıdem cezası: ' || k.ad || coalesce(' (' || left(p_gerekce, 140) || ')', '') || '. '
    || case when dus > 0 then 'Kıdemin ' || oyun.kidem_sayi(dus) || ' puan düştü (' || oyun.kidem_sayi(puan) || ' → ' || oyun.kidem_sayi(puan - dus) || ').'
            else 'Kıdemin zaten düşük olduğu için puan düşmedi, ama ceza siciline işlendi.' end
    || case when kat > 1 then ' Son 30 günde başka cezan olduğu için ' || oyun.kidem_sayi(kat) || ' kat uygulandı.' else '' end
    || ' 30 gün temiz kalırsan sicilin sıfırlanır.', t);
  return dus;
exception when others then
  raise warning 'kidem_cezalandir (%/%): %', p_kod, p_ref, sqlerrm;
  return 0;
end $$;

-- Haksız çıkan cezanın kıdemini geri ver (istinafta bozma, MASAK geri alma, yönetim kararı).
create or replace function oyun.kidem_ceza_iade(p_ref text, p_not text default null)
returns numeric language plpgsql security definer set search_path to '' as $$
declare r oyun.kidem_ceza; t timestamptz := oyun.simdi(); ad text;
begin
  select * into r from oyun.kidem_ceza where ref = p_ref and iade_at is null for update;
  if r.id is null then return 0; end if;
  update oyun.kidem_ceza set iade_at = t, iade_not = left(p_not, 300) where id = r.id;
  if r.dusen > 0 then
    perform oyun.cuzdanim(r.user_id);
    update oyun.cuzdan set kidem = kidem + r.dusen where user_id = r.user_id;
  end if;
  ad := (select x.ad from oyun.kidem_ceza_tur x where x.kod = r.kod);
  perform oyun.bildir(r.user_id, '📈 Kıdem iadesi: "' || coalesce(ad, r.kod) || '" cezası kaldırıldı'
    || coalesce(' (' || left(p_not, 140) || ')', '') || '. ' || oyun.kidem_sayi(r.dusen) || ' kıdem puanın geri verildi.', t);
  return r.dusen;
exception when others then
  raise warning 'kidem_ceza_iade (%): %', p_ref, sqlerrm;
  return 0;
end $$;

-- ---------- Kancalar ----------
create or replace function oyun.tg_kidem_mod_kisit()
returns trigger language plpgsql security definer set search_path to '' as $$
declare n int;
begin
  if new.hedef is null then return null; end if;
  if new.kod = 'sustur' then
    select count(*) into n from oyun.mod_kisit
     where hedef = new.hedef and kod = 'sustur' and baslangic > coalesce(new.baslangic, now()) - interval '7 days';
    if n >= 3 then
      perform oyun.kidem_cezalandir(new.hedef, 'sohbet_tekrar', 'mod_kisit:' || new.id, 'bu hafta ' || n || '. susturma');
    end if;
  elsif new.kod = 'engel' then
    -- Yedek/mükerrer hesap kapatmaları kıdem cezası değildir (hesap zaten kapanır).
    if coalesce(new.gerekce, '') ~* '(hesap|yedek|besleme|mükerrer|mukerrer|cihaz)' then return null; end if;
    if new.bitis is not null and new.bitis - coalesce(new.baslangic, now()) <= interval '24 hours' then
      perform oyun.kidem_cezalandir(new.hedef, 'uzaklastirma', 'mod_kisit:' || new.id, null);
    else
      perform oyun.kidem_cezalandir(new.hedef, 'agir_ihlal', 'mod_kisit:' || new.id, null);
    end if;
  end if;
  return null;
exception when others then return null;
end $$;
drop trigger if exists kidem_mod_kisit on oyun.mod_kisit;
create trigger kidem_mod_kisit after insert on oyun.mod_kisit
  for each row when (new.kod in ('sustur', 'engel')) execute function oyun.tg_kidem_mod_kisit();

create or replace function oyun.kidem_dava_kod(p_karar text, p_tur text)
returns text language sql immutable set search_path to '' as $$
  select case
    when p_karar is null or p_karar in ('beraat', 'dusme', 'tazminat', 'parti_para') then null
    when p_tur = 'rusvet' then 'mahkeme_rusvet'
    when p_karar in ('aday_yasagi', 'vekillik_dusur', 'musadere') then 'mahkeme_en_agir'
    when p_tur in ('yolsuzluk', 'dolandiricilik') then 'mahkeme_yolsuzluk'
    when p_karar in ('sustur_1h', 'para_50b', 'para_tutar') then 'mahkeme_agir'
    when p_karar in ('sustur_1g', 'para_10b') then 'mahkeme_orta'
    when p_karar in ('uyari', 'sustur_1s') then 'mahkeme_hafif'
    else 'mahkeme_orta' end
$$;

create or replace function oyun.tg_kidem_dava()
returns trigger language plpgsql security definer set search_path to '' as $$
declare kod text; a record;
begin
  if new.davali is null or new.davali_kurum_tur is not null then return null; end if;
  kod := case when coalesce(new.kesin, false) and new.durum = 'karar' then oyun.kidem_dava_kod(new.karar, new.tur) end;
  select k.ref, k.kod into a from oyun.kidem_ceza k
   where (k.ref = 'dava:' || new.id or k.ref like 'dava:' || new.id || ':%') and k.iade_at is null
   order by k.zaman desc limit 1;
  if a.kod is not distinct from kod then return null; end if;      -- değişiklik yok (aynı ceza zaten uygulanmış ya da hiç ceza yok)
  if a.ref is not null then
    perform oyun.kidem_ceza_iade(a.ref, case when kod is null then 'karar bozuldu' else 'karar değişti' end);
  end if;
  if kod is not null then
    perform oyun.kidem_cezalandir(new.davali, kod,
      case when exists (select 1 from oyun.kidem_ceza k where k.ref = 'dava:' || new.id)
           then 'dava:' || new.id || ':' || kod || ':' || extract(epoch from clock_timestamp())::bigint
           else 'dava:' || new.id end,
      'Dosya ' || new.id);
  end if;
  return null;
exception when others then return null;
end $$;
drop trigger if exists kidem_dava on oyun.adliye_davalar;
create trigger kidem_dava after update of kesin, karar, durum on oyun.adliye_davalar
  for each row when (new.kesin is distinct from old.kesin or new.karar is distinct from old.karar or new.durum is distinct from old.durum)
  execute function oyun.tg_kidem_dava();

create or replace function oyun.tg_kidem_masak()
returns trigger language plpgsql security definer set search_path to '' as $$
declare eski text := case when tg_op = 'UPDATE' then old.durum end;
begin
  if new.user_id is null then return null; end if;
  if eski = 'el_koyuldu' and new.durum is distinct from 'el_koyuldu' then
    perform oyun.kidem_ceza_iade('masak:' || new.id || ':el', case when new.durum = 'ihtar' then 'el konulan para iade edildi' else 'MASAK işlemi geri aldı' end);
  end if;
  if eski = 'ihtar' and new.durum is distinct from 'ihtar' and new.durum is distinct from 'el_koyuldu' then
    perform oyun.kidem_ceza_iade('masak:' || new.id || ':ihtar', 'MASAK ihtarı geri alındı');
  end if;
  if new.durum = 'el_koyuldu' and eski is distinct from 'el_koyuldu' then
    perform oyun.kidem_cezalandir(new.user_id, 'masak_el', 'masak:' || new.id || ':el', 'MASAK dosyası ' || new.id);
  elsif new.durum = 'ihtar' and eski is distinct from 'ihtar' and eski is distinct from 'el_koyuldu' then
    perform oyun.kidem_cezalandir(new.user_id, 'masak_ihtar', 'masak:' || new.id || ':ihtar', 'MASAK dosyası ' || new.id);
  end if;
  return null;
exception when others then return null;
end $$;
drop trigger if exists kidem_masak on oyun.masak;
create trigger kidem_masak after insert or update of durum on oyun.masak
  for each row execute function oyun.tg_kidem_masak();

create or replace function oyun.tg_kidem_gk()
returns trigger language plpgsql security definer set search_path to '' as $$
declare eski text := case when tg_op = 'UPDATE' then old.durum end;
begin
  if new.user_id is null then return null; end if;
  if new.durum = 'uygulandi' and eski is distinct from 'uygulandi' then
    if new.tur = 'kinama' then
      perform oyun.kidem_cezalandir(new.user_id, 'meclis_kinama', 'gk:' || new.id, null);
    elsif new.tur = 'cikarma' then
      perform oyun.kidem_cezalandir(new.user_id, 'meclis_cikarma', 'gk:' || new.id, coalesce(new.birlesim_sayi, 1) || ' birleşim');
    end if;
  elsif eski = 'uygulandi' and new.durum is distinct from 'uygulandi' then
    perform oyun.kidem_ceza_iade('gk:' || new.id, 'Meclis disiplin cezası kaldırıldı');
  end if;
  return null;
exception when others then return null;
end $$;
drop trigger if exists kidem_gk on oyun.gk_disiplin;
create trigger kidem_gk after insert or update of durum on oyun.gk_disiplin
  for each row execute function oyun.tg_kidem_gk();

create or replace function oyun.tg_kidem_pdk()
returns trigger language plpgsql security definer set search_path to '' as $$
begin
  if new.hedef is null then return null; end if;
  if new.durum = 'kesin' and new.sonuc = 'kesin' and coalesce(new.itiraz_sonuc, '') <> 'iptal'
     and old.durum is distinct from 'kesin' then
    perform oyun.kidem_cezalandir(new.hedef, 'parti_ihrac', 'pdk:' || new.id,
      (select 'parti: ' || p.kisa from oyun.partiler p where p.id = new.parti_id));
  end if;
  return null;
exception when others then return null;
end $$;
drop trigger if exists kidem_pdk on oyun.pdk_dosya;
create trigger kidem_pdk after update of durum on oyun.pdk_dosya
  for each row when (new.durum is distinct from old.durum) execute function oyun.tg_kidem_pdk();

create or replace function oyun.tg_kidem_kredi()
returns trigger language plpgsql security definer set search_path to '' as $$
begin
  perform oyun.kidem_cezalandir(new.user_id, 'kredi_takip', 'kredi:' || new.id, 'kredi no ' || new.id);
  return null;
exception when others then return null;
end $$;
drop trigger if exists kidem_kredi on oyun.krediler;
create trigger kidem_kredi after update of durum on oyun.krediler
  for each row when (new.durum = 'takip' and old.durum is distinct from 'takip') execute function oyun.tg_kidem_kredi();

-- ---------- İstemci RPC'leri ----------
-- Herkese açık kural listesi (Fiyat Tarifesi "Kıdem neyle düşer?" ve Yardım).
create or replace function public.kidem_ceza_kurallari()
returns jsonb language sql stable security definer set search_path to '' as $$
  select jsonb_build_object(
    'kurallar', coalesce((select jsonb_agg(jsonb_build_object('kod', kod, 'ad', ad, 'oran', oran, 'grup', grup, 'aciklama', aciklama) order by sira)
                          from oyun.kidem_ceza_tur where aktif and oran > 0), '[]'::jsonb),
    'tekrar', '30 gün içinde 2. ceza 1,5 kat, 3. ve sonrakiler 2 kat uygulanır; 30 gün temiz kalanın sicili sıfırlanır.',
    'sinir', 'Tek cezada en fazla bir statü basamağı düşülür. Şirketin, partin ve makamın elinden alınmaz; kıdemin yeniden yükselene kadar yeni kuruluş ve adaylık hakların kapanır.',
    'iade', 'Ceza istinafta bozulur, MASAK işlemi geri alınır ya da Meclis cezası kaldırılırsa düşen kıdem geri verilir.',
    'dusmez', 'Oyuna girmemek, seçim kaybetmek, adaylıktan çekilmek, partiden kendi isteğinle ayrılmak ve ilk iki sohbet susturması kıdem düşürmez. Oyuncular birbirinin kıdemini doğrudan düşüremez.')
$$;

-- Oyuncunun kendi kıdem cezası sicili.
create or replace function public.kidem_sicilim()
returns jsonb language plpgsql stable security definer set search_path to '' as $$
declare u uuid := auth.uid();
begin
  if u is null then raise exception 'Giriş yapmalısın.'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', c.id, 'ad', coalesce(tu.ad, c.kod), 'dusen', c.dusen, 'katsayi', c.katsayi,
      'zaman', c.zaman, 'iade', c.iade_at is not null, 'aktif', c.iade_at is null and c.zaman > oyun.simdi() - interval '30 days') order by c.zaman desc)
    from (select * from oyun.kidem_ceza where user_id = u order by zaman desc limit 50) c
    left join oyun.kidem_ceza_tur tu on tu.kod = c.kod), '[]'::jsonb);
end $$;

-- Yönetim: haksız cezayı geri ver (yönetici ya da moderatör).
create or replace function public.yk_kidem_ceza_iade(p_id bigint, p_not text)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare u uuid := auth.uid(); r oyun.kidem_ceza; d numeric;
begin
  if u is null or not (coalesce((select yonetici from oyun.profiller where id = u), false)
                       or exists (select 1 from oyun.moderatorler m where m.user_id = u)) then
    raise exception 'Bu işlemi yalnız oyun yönetimi yapabilir.';
  end if;
  if coalesce(trim(p_not), '') = '' then raise exception 'İade gerekçesi yazmalısın.'; end if;
  select * into r from oyun.kidem_ceza where id = p_id;
  if r.id is null then raise exception 'Kıdem cezası bulunamadı.'; end if;
  if r.iade_at is not null then raise exception 'Bu ceza zaten iade edilmiş.'; end if;
  d := oyun.kidem_ceza_iade(r.ref, 'yönetim kararı: ' || p_not);
  return jsonb_build_object('ok', true, 'iade', d);
end $$;

-- Yönetim: oran değiştir (yalnız oyun yöneticisi). 0 yazılırsa o kural kapanır.
create or replace function public.yk_kidem_ceza_oran(p_kod text, p_oran numeric)
returns jsonb language plpgsql security definer set search_path to '' as $$
declare u uuid := auth.uid();
begin
  if u is null or not coalesce((select yonetici from oyun.profiller where id = u), false) then
    raise exception 'Bu işlemi yalnızca oyunun yöneticisi yapabilir.';
  end if;
  if p_oran is null or p_oran < 0 or p_oran > 50 then raise exception 'Oran %%0 ile %%50 arasında olmalı.'; end if;
  update oyun.kidem_ceza_tur set oran = p_oran, aktif = p_oran > 0 where kod = p_kod;
  if not found then raise exception 'Böyle bir kıdem cezası kuralı yok.'; end if;
  return jsonb_build_object('ok', true, 'kod', p_kod, 'oran', p_oran);
end $$;

revoke all on function oyun.kidem_cezalandir(uuid, text, text, text) from public, anon, authenticated;
revoke all on function oyun.kidem_ceza_iade(text, text) from public, anon, authenticated;
revoke all on function public.kidem_ceza_kurallari() from public, anon;
revoke all on function public.kidem_sicilim() from public, anon;
revoke all on function public.yk_kidem_ceza_iade(bigint, text) from public, anon;
revoke all on function public.yk_kidem_ceza_oran(text, numeric) from public, anon;
grant execute on function public.kidem_ceza_kurallari() to authenticated;
grant execute on function public.kidem_sicilim() to authenticated;
grant execute on function public.yk_kidem_ceza_iade(bigint, text) to authenticated;
grant execute on function public.yk_kidem_ceza_oran(text, numeric) to authenticated;
