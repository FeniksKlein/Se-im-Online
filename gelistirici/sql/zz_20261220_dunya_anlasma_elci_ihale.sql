-- =====================================================================
--  20.12.2026 · DÜNYA MASASI 2: ANLAŞMALAR + MECLİS ONAYI, SAVUNMA İHALELERİ, BÜYÜKELÇİLER
--  (Ercan: "Anlaşmalar + Meclis onayı, Savunma ihaleleri, 12 büyükelçilik makamı")
--
--  1) ANLAŞMALAR: Dışişleri Bakanı (boşsa CB vekâleten) bir ülkeyle anlaşma imzalar.
--     Gerçek usul: "…Anlaşmasının Onaylanmasının Uygun Bulunduğuna Dair Kanun" Meclis'e gelir,
--     vekiller oylar, CB yayımlar ya da veto eder. Kabul → 30 gün kalıcı günlük Hazine geliri +
--     ilişki/ticaret/güven (+savunmada hazırlık); dünya dengeleri uygulanır. Ret → ilişki −4, güven −3.
--     Kanun akışına dokunulmaz: kanunlar.veri.dunya_anlasma taşıyan kanun durum değiştirince
--     ayrı bir tetikleyici sonucu işler (hata kanun akışını asla bozmaz).
--  2) SAVUNMA İHALELERİ: mevcut kamu ihale sistemi; projeye "girebilecek sektörler" ve
--     "ordunun hazırlığına katkı" eklendi. 4 yeni Milli Savunma projesi (sanayi/bilişim).
--  3) BÜYÜKELÇİLER: makamlar.tur = 'elci', bakanlik sütununda ülke kodu. CB teklif eder,
--     aday kabul eder. Başka kamu görevi olan elçi olamaz; elçi başka göreve gelirse elçilik biter.
--     Elçi: kültür haftası (ilişki), ticaret heyeti (ticaret), durum raporu (güven). Maaş 240.000 ₺ × endeks.
-- =====================================================================

/* ---------------------------------------------------------------- 1) ANLAŞMALAR */
create table if not exists oyun.dunya_anlasma_tur(
  kod text primary key, ad text not null, ad_ilgi text not null, aciklama text not null,
  sektor text, min_iliski numeric not null default 0, muttefik_min numeric, max_gerilim numeric not null default 60,
  bedel numeric not null, gunluk numeric not null, sure_gun int not null default 30,
  iliski numeric not null default 0, ticaret numeric not null default 0, guven numeric not null default 0, hazirlik numeric not null default 0,
  sira int not null default 0
);
alter table oyun.dunya_anlasma_tur enable row level security;
insert into oyun.dunya_anlasma_tur(kod, ad, ad_ilgi, aciklama, sektor, min_iliski, muttefik_min, max_gerilim, bedel, gunluk, sure_gun, iliski, ticaret, guven, hazirlik, sira) values
 ('ticaret', 'Ticari İş Birliği Anlaşması', 'Ticari İş Birliği Anlaşmasının', 'Gümrük kolaylığı ve karşılıklı yatırım. En çok kazandıran anlaşma.', null, 10, null, 50, 0.3, 0.35, 30, 4, 10, 2, 0, 1),
 ('turizm', 'Turizm ve Vize Kolaylığı Anlaşması', 'Turizm ve Vize Kolaylığı Anlaşmasının', 'Vize kolaylığı ve turizm iş birliği. Yalnız turizm bağı olan ülkelerle.', 'turizm', 0, null, 60, 0.2, 0.25, 30, 3, 4, 1, 0, 2),
 ('enerji', 'Enerji Tedarik Anlaşması', 'Enerji Tedarik Anlaşmasının', 'Uygun fiyatlı enerji tedariki. Yalnız enerji satan ülkelerle.', 'akaryakit', 5, null, 50, 0.3, 0.3, 30, 3, 5, 2, 0, 3),
 ('savunma', 'Savunma Sanayii İş Birliği Anlaşması', 'Savunma Sanayii İş Birliği Anlaşmasının', 'Ortak üretim ve teknoloji paylaşımı. Ordunun hazırlığını artırır; rakip ülkeler tepki gösterir.', null, 40, 10, 40, 0.3, 0.1, 30, 6, 3, 3, 6, 4)
on conflict (kod) do nothing;

create table if not exists oyun.dunya_anlasma(
  id bigserial primary key,
  ulke text not null references oyun.dunya_ulke(kod),
  tur text not null references oyun.dunya_anlasma_tur(kod),
  durum text not null default 'mecliste' check (durum in ('mecliste','yururlukte','reddedildi','sona_erdi')),
  kanun_id bigint,
  imzalayan uuid,
  gunluk numeric not null default 0,
  zaman timestamptz not null default now(),
  yururluk timestamptz, bitis timestamptz, sonuc text
);
create index if not exists dunya_anlasma_durum_i on oyun.dunya_anlasma(durum);
alter table oyun.dunya_anlasma enable row level security;

create or replace function oyun.dunya_anlasma_gunluk()
returns numeric language sql stable set search_path to '' as $$
  select case when oyun.dunya_aktif() then coalesce(round(sum(gunluk), 3), 0) else 0 end from oyun.dunya_anlasma where durum = 'yururlukte'
$$;

create or replace function oyun.dunya_anlasma_yururluk(p_id bigint)
returns void language plpgsql set search_path to '' as $$
declare an oyun.dunya_anlasma; tt oyun.dunya_anlasma_tur; u oyun.dunya_ulke; yan jsonb; m text; t timestamptz := oyun.simdi();
begin
  select * into an from oyun.dunya_anlasma where id = p_id for update;
  if an.id is null or an.durum <> 'mecliste' then return; end if;
  select * into tt from oyun.dunya_anlasma_tur where kod = an.tur;
  select * into u from oyun.dunya_ulke where kod = an.ulke for update;
  update oyun.dunya_ulke set iliski = oyun.sinir(iliski + tt.iliski, -100, 100), ticaret = oyun.sinir(ticaret + tt.ticaret, 0, 100),
         guven = oyun.sinir(guven + tt.guven, 0, 100) where kod = u.kod;
  if tt.hazirlik <> 0 then update oyun.dunya_ayar set hazirlik = oyun.sinir(hazirlik + tt.hazirlik, 0, 100) where id; end if;
  yan := oyun.dunya_denge_uygula(u.kod, tt.iliski);
  update oyun.dunya_anlasma set durum = 'yururlukte', yururluk = t, bitis = t + make_interval(days => tt.sure_gun),
         sonuc = 'Meclis onayladı.' where id = an.id;
  m := format('Türkiye ile %s arasındaki %s Meclis''in onayıyla yürürlüğe girdi. %s gün boyunca Hazine''ye günde %s milyar ₺ ek gelir getirecek; ilişki %s puan arttı.%s %s',
       u.ad, tt.ad, tt.sure_gun, replace(round(an.gunluk, 2)::text, '.', ','), tt.iliski,
       case when tt.hazirlik > 0 then format(' Ordunun hazırlığı %s puan arttı.', tt.hazirlik) else '' end, oyun.dunya_denge_metin(yan));
  perform oyun.dunya_haber_ekle(u.kod, 'anlasma', format('%s ile %s yürürlükte', u.ad, lower(tt.ad)), btrim(m), jsonb_build_object('iliski', tt.iliski, 'denge', yan));
  if an.imzalayan is not null then perform oyun.bildir(an.imzalayan, m, t); end if;
  perform oyun.dunya_endeks_hesapla(); perform oyun.dunya_onbellek_yap();
end $$;

create or replace function oyun.dunya_anlasma_ret(p_id bigint, p_neden text)
returns void language plpgsql set search_path to '' as $$
declare an oyun.dunya_anlasma; tt oyun.dunya_anlasma_tur; u oyun.dunya_ulke; m text; t timestamptz := oyun.simdi();
begin
  select * into an from oyun.dunya_anlasma where id = p_id for update;
  if an.id is null or an.durum <> 'mecliste' then return; end if;
  select * into tt from oyun.dunya_anlasma_tur where kod = an.tur;
  select * into u from oyun.dunya_ulke where kod = an.ulke for update;
  update oyun.dunya_ulke set iliski = oyun.sinir(iliski - 4, -100, 100), guven = oyun.sinir(guven - 3, 0, 100) where kod = u.kod;
  update oyun.dunya_anlasma set durum = 'reddedildi', sonuc = coalesce(p_neden, 'Meclis onaylamadı.') where id = an.id;
  m := format('%s ile imzalanan %s onaylanmadı (%s). %s bu sonuca tepki gösterdi: ilişki 4, güven 3 puan düştü. Aynı anlaşma 7 gün sonra yeniden imzalanabilir.',
       u.ad, tt.ad, coalesce(p_neden, 'Meclis reddetti'), u.ad);
  perform oyun.dunya_haber_ekle(u.kod, 'anlasma_ret', format('%s ile anlaşma onaylanmadı', u.ad), m, '{"iliski": -4, "guven": -3}'::jsonb);
  if an.imzalayan is not null then perform oyun.bildir(an.imzalayan, m, t); end if;
  perform oyun.dunya_endeks_hesapla(); perform oyun.dunya_onbellek_yap();
end $$;

create or replace function oyun.dunya_anlasma_kanun_tg()
returns trigger language plpgsql security definer set search_path to '' as $$
declare aid bigint;
begin
  if not (coalesce(new.veri, '{}'::jsonb) ? 'dunya_anlasma') or new.durum is not distinct from old.durum then return new; end if;
  aid := (new.veri->>'dunya_anlasma')::bigint;
  if new.durum = 'yururlukte' then perform oyun.dunya_anlasma_yururluk(aid);
  elsif new.durum in ('ret', 'dustu', 'kaduk', 'geri_cekildi', 'aym_iptal') then
    perform oyun.dunya_anlasma_ret(aid, case new.durum when 'ret' then 'Meclis reddetti' when 'dustu' then 'veto sonrası Meclis ısrar etmedi'
      when 'kaduk' then 'kanun kadük oldu' when 'geri_cekildi' then 'teklif geri çekildi' else 'Anayasa Mahkemesi iptal etti' end);
  end if;
  return new;
exception when others then
  raise warning 'dunya_anlasma_kanun_tg: %', sqlerrm;
  return new;
end $$;
drop trigger if exists dunya_anlasma_kanun on oyun.kanunlar;
create trigger dunya_anlasma_kanun after update of durum on oyun.kanunlar for each row execute function oyun.dunya_anlasma_kanun_tg();

/* ---------------------------------------------------------------- 3) BÜYÜKELÇİLER (tablolar) */
create table if not exists oyun.dunya_elci_teklif(
  id bigserial primary key, ulke text not null references oyun.dunya_ulke(kod), aday uuid not null, teklif_eden uuid not null,
  zaman timestamptz not null default now(), durum text not null default 'bekliyor' check (durum in ('bekliyor','kabul','ret','iptal','sure_doldu')),
  cevap_zaman timestamptz
);
create index if not exists dunya_elci_teklif_aday_i on oyun.dunya_elci_teklif(aday) where durum = 'bekliyor';
alter table oyun.dunya_elci_teklif enable row level security;
create table if not exists oyun.dunya_elci_islem(
  id bigserial primary key, user_id uuid not null, ulke text not null references oyun.dunya_ulke(kod), tur text not null,
  zaman timestamptz not null default now(), metin text, sonuc jsonb
);
create index if not exists dunya_elci_islem_i on oyun.dunya_elci_islem(ulke, tur, zaman desc);
alter table oyun.dunya_elci_islem enable row level security;

insert into oyun.kidem_kaynak(kod, ad, puan, gunluk_tavan, sira) values ('elci_gorev', 'Büyükelçilik görevi (kültür haftası, ticaret heyeti, rapor)', 1, 1, 203)
on conflict (kod) do nothing;

-- makam adı ve maaşı
do $do$
declare d text;
begin
  d := pg_get_functiondef('oyun.makam_ad(text,smallint,text)'::regprocedure);
  if strpos(d, '''elci''') = 0 then
    d := replace(d, $q$ when 'grup_bskv' then 'grup başkanvekilliği'$q$,
                    $q$ when 'grup_bskv' then 'grup başkanvekilliği'
 when 'elci' then coalesce((select ad from oyun.dunya_ulke where kod=p_bakanlik),'?')||' büyükelçiliği'$q$);
    if strpos(d, '''elci''') = 0 then raise exception 'makam_ad: değişiklik uygulanamadı'; end if;
    execute d;
  end if;
  d := pg_get_functiondef('oyun.makam_maasi(text,smallint)'::regprocedure);
  if strpos(d, '''elci''') = 0 then
    d := replace(d, $q$when 'cb_sozcu' then 280000$q$, $q$when 'cb_sozcu' then 280000 when 'elci' then 240000$q$);
    if strpos(d, '''elci''') = 0 then raise exception 'makam_maasi: değişiklik uygulanamadı'; end if;
    execute d;
  end if;
end $do$;

-- Elçi başka bir kamu görevine gelirse elçiliği biter.
create or replace function oyun.dunya_elci_bagdasmazlik_tg()
returns trigger language plpgsql security definer set search_path to '' as $$
declare r record;
begin
  if new.bit is not null or new.tur = 'elci' then return new; end if;
  for r in select id from oyun.makamlar where user_id = new.user_id and tur = 'elci' and bit is null and id <> new.id loop
    perform oyun.makam_bitir(r.id, oyun.simdi(), 'gorev_bagdasmazligi');
  end loop;
  return new;
end $$;
drop trigger if exists dunya_elci_bagdasmazlik on oyun.makamlar;
create trigger dunya_elci_bagdasmazlik after insert on oyun.makamlar for each row execute function oyun.dunya_elci_bagdasmazlik_tg();

/* ---------------------------------------------------------------- yeni işlemler */
create or replace function oyun.dunya_islem2(p_user uuid, p_yonetici boolean, p_islem text, v jsonb)
returns jsonb language plpgsql set search_path to '' as $$
declare
  y jsonb := oyun.dunya_yetki(p_user); a oyun.dunya_ayar; u oyun.dunya_ulke; pr oyun.profiller; h oyun.profiller;
  tt oyun.dunya_anlasma_tur; aid bigint; kid bigint; n int; s record; mt text; baslik text; gun numeric; son timestamptz;
  m oyun.makamlar; tk oyun.dunya_elci_teklif; t timestamptz := oyun.simdi(); bk uuid; ara text; sonuc jsonb; metin text; kasa numeric;
begin
  select * into a from oyun.dunya_ayar where id;
  select * into pr from oyun.profiller where id = p_user;
  if not a.aktif and not p_yonetici then raise exception 'Dünya sistemi henüz açılmadı.'; end if;

  /* ---------- ANLAŞMA İMZALA ---------- */
  if p_islem = 'anlasma' then
    if not (y->>'dis_bakan')::boolean then
      raise exception 'Uluslararası anlaşmayı Dışişleri Bakanı imzalar; bakanlık boşsa Cumhurbaşkanı vekâleten imzalar.';
    end if;
    select * into tt from oyun.dunya_anlasma_tur where kod = v->>'tur';
    if tt.kod is null then raise exception 'Anlaşma türü hatalı.'; end if;
    select * into u from oyun.dunya_ulke where kod = v->>'ulke' for update;
    if u.kod is null then raise exception 'Ülke bulunamadı.'; end if;
    if tt.sektor is not null and not (tt.sektor = any(u.sektorler)) then
      raise exception '% % ile yapılamaz: bu anlaşma için iki ülke arasında % bağı olmalı.', tt.ad, u.ad,
        case tt.sektor when 'turizm' then 'turizm' when 'akaryakit' then 'enerji' else tt.sektor end;
    end if;
    if u.iliski < (case when u.ittifak and tt.muttefik_min is not null then tt.muttefik_min else tt.min_iliski end) then
      raise exception '% için % ile ilişki en az % olmalı (şu an %).', tt.ad, u.ad,
        case when u.ittifak and tt.muttefik_min is not null then tt.muttefik_min else tt.min_iliski end, round(u.iliski);
    end if;
    if u.gerilim > tt.max_gerilim then raise exception '% ile gerilim çok yüksek (% / en çok %). Önce gerilimi düşür.', u.ad, round(u.gerilim), tt.max_gerilim; end if;
    perform pg_advisory_xact_lock(hashtext('dunya_anlasma'));
    if exists (select 1 from oyun.dunya_anlasma where ulke = u.kod and tur = tt.kod and durum in ('mecliste', 'yururlukte')) then
      raise exception '% ile bu anlaşma zaten Meclis''te ya da yürürlükte.', u.ad;
    end if;
    select max(zaman) into son from oyun.dunya_anlasma where ulke = u.kod and tur = tt.kod and durum = 'reddedildi';
    if son is not null and son > t - interval '7 days' then
      raise exception 'Bu anlaşma yakın zamanda onaylanmadı; % tarihinden sonra yeniden imzalanabilir.', to_char((son + interval '7 days') at time zone 'Europe/Istanbul', 'DD.MM HH24:MI');
    end if;
    select count(*) into n from oyun.dunya_anlasma where durum = 'mecliste';
    if n >= 2 then raise exception 'Meclis''te onay bekleyen 2 anlaşma var; biri sonuçlanınca yenisi imzalanabilir.'; end if;
    select count(*) into n from oyun.kanunlar where durum in ('gorusmede','oylamada','cb_onayinda','israr','halkoylamasinda') and tur <> 'butce';
    if n >= 40 then raise exception 'Meclis gündemi dolu (% teklif). Teklifler sonuçlandıkça anlaşma gönderilebilir.', n; end if;

    perform oyun.dunya_kasa_dus('disisleri', tt.bedel, 'ziyaret', format('%s imzası: %s', tt.ad, u.ad));
    gun := round(tt.gunluk * u.agirlik, 3);
    insert into oyun.dunya_anlasma(ulke, tur, imzalayan, gunluk, zaman) values (u.kod, tt.kod, p_user, gun, t) returning id into aid;
    baslik := format('Türkiye–%s %s Onaylanmasının Uygun Bulunduğuna Dair Kanun', u.ad, tt.ad_ilgi);
    mt := format(E'%s %s, %s ile %s imzaladı. Anlaşmanın onaylanmasının uygun bulunduğuna dair kanun Cumhurbaşkanlığınca Türkiye Büyük Millet Meclisine sunulmuştur.\n\nAnlaşma: %s\n\nKabul edilirse: %s gün boyunca Hazine''ye günde %s milyar ₺ ek gelir; %s ile ilişki +%s, ticaret +%s, güven +%s%s. Dünya dengeleri gereği rakip ülkeler bundan etkilenebilir.\n\nReddedilirse: %s ile ilişki 4, güven 3 puan düşer.',
           case when exists (select 1 from oyun.makamlar where user_id = p_user and tur = 'bakan' and bakanlik = 'disisleri' and bit is null) then 'Dışişleri Bakanı' else 'Cumhurbaşkanı (vekâleten)' end,
           pr.kad, u.ad, lower(tt.ad), tt.aciklama, tt.sure_gun, replace(round(gun, 2)::text, '.', ','), u.ad, tt.iliski, tt.ticaret, tt.guven,
           case when tt.hazirlik > 0 then format(', ordunun hazırlığı +%s', tt.hazirlik) else '' end, u.ad);
    select * into s from oyun.kanun_suresi();
    insert into oyun.kanunlar(tur, baslik, metin, veri, teklif_eden, teklif_parti, teklif_at, oy_bas, oy_bit)
      values ('serbest', baslik, mt, jsonb_build_object('dunya_anlasma', aid, 'ulke', u.kod, 'anlasma_tur', tt.kod), null, null, t, t + s.gorusme, t + s.gorusme + s.oylama)
      returning id into kid;
    update oyun.kanunlar set teklif_eden = p_user, teklif_parti = pr.parti_id where id = kid;
    update oyun.dunya_anlasma set kanun_id = kid where id = aid;
    insert into oyun.bildirimler(user_id, zaman, metin)
      select m2.user_id, t, format('Uluslararası anlaşma Meclis''te: "%s". Oylama %s''da başlıyor.', baslik, to_char((t + s.gorusme) at time zone 'Europe/Istanbul', 'DD.MM HH24:MI'))
      from oyun.makamlar m2 where m2.tur = 'mv' and m2.bit is null and m2.user_id <> p_user;
    perform oyun.olay('meclis', format('%s ile %s imzalandı ve Meclis''e sunuldu.', u.ad, lower(tt.ad)), null, pr.parti_id, t);
    perform oyun.dunya_haber_ekle(u.kod, 'anlasma_imza', format('%s ile %s imzalandı', u.ad, lower(tt.ad)),
      format('%s %s ile %s imzalandı. Anlaşma Meclis onayından sonra yürürlüğe girecek.', pr.kad, u.ad, lower(tt.ad)), '{}'::jsonb);
    perform oyun.dunya_onbellek_yap();
    return jsonb_build_object('tamam', true, 'mesaj', format('%s imzalandı ve Meclis''e gönderildi. Vekiller oyladıktan sonra Cumhurbaşkanı onaylarsa yürürlüğe girer.', tt.ad), 'kanun_id', kid);
  end if;

  /* ---------- ELÇİ ADAYI ARA (Cumhurbaşkanı) ---------- */
  if p_islem = 'elci_aday' then
    if not (y->>'cb')::boolean then raise exception 'Büyükelçileri Cumhurbaşkanı atar.'; end if;
    ara := lower(btrim(coalesce(v->>'ara', '')));
    if char_length(ara) < 2 then return '[]'::jsonb; end if;
    return coalesce((select jsonb_agg(x) from (
      select jsonb_build_object('kad', q.kad, 'ad', coalesce(nullif(q.ad_soyad, ''), q.kad), 'il', (select ad from oyun.iller where id = q.il_id),
        'gorev', (select string_agg(oyun.makam_ad(mk.tur, mk.il_id, mk.bakanlik), ', ') from oyun.makamlar mk where mk.user_id = q.id and mk.bit is null)) x
      from oyun.profiller q
      where not q.yasakli and q.id <> p_user and (lower(q.kad) like '%' || ara || '%' or lower(coalesce(q.ad_soyad, '')) like '%' || ara || '%')
      order by (lower(q.kad) like ara || '%' or lower(coalesce(q.ad_soyad, '')) like ara || '%') desc, q.son_gorulme desc nulls last
      limit 15) z), '[]'::jsonb);
  end if;

  /* ---------- ELÇİ ATA (teklif) ---------- */
  if p_islem = 'elci_ata' then
    if not (y->>'cb')::boolean then raise exception 'Büyükelçileri Cumhurbaşkanı atar.'; end if;
    select * into u from oyun.dunya_ulke where kod = v->>'ulke';
    if u.kod is null then raise exception 'Ülke bulunamadı.'; end if;
    h := oyun.profil_bul(v->>'kad');
    if h.id = p_user then raise exception 'Kendini büyükelçi atayamazsın.'; end if;
    if h.yasakli then raise exception 'Kısıtlı hesaba teklif gönderilemez.'; end if;
    if exists (select 1 from oyun.makamlar where tur = 'elci' and bakanlik = u.kod and bit is null) then
      raise exception '% Büyükelçiliği dolu; önce mevcut büyükelçiyi görevden almalısın.', u.ad;
    end if;
    if exists (select 1 from oyun.makamlar where user_id = h.id and bit is null) then
      raise exception '% şu an başka bir kamu görevinde (%). Büyükelçi başka görev yapamaz.', coalesce(nullif(h.ad_soyad, ''), h.kad),
        (select string_agg(oyun.makam_ad(mk.tur, mk.il_id, mk.bakanlik), ', ') from oyun.makamlar mk where mk.user_id = h.id and mk.bit is null);
    end if;
    if coalesce(oyun.yargic_maasi(h.id), 0) > 0 then raise exception 'Yüksek Mahkeme üyesi büyükelçi olamaz.'; end if;
    update oyun.dunya_elci_teklif set durum = 'iptal', cevap_zaman = t where ulke = u.kod and durum = 'bekliyor';
    insert into oyun.dunya_elci_teklif(ulke, aday, teklif_eden, zaman) values (u.kod, h.id, p_user, t);
    perform oyun.bildir(h.id, format('Cumhurbaşkanı %s seni %s Büyükelçisi olarak atamak istiyor (maaş günde %s ₺). Devlet › Dünya Masası''ndan 72 saat içinde kabul et ya da reddet. Büyükelçi başka kamu görevi yapamaz.',
      pr.kad, u.ad, oyun.tl(round(oyun.makam_maasi('elci', null)))), t);
    return jsonb_build_object('tamam', true, 'mesaj', format('%s için %s adlı oyuncuya teklif gönderildi.', u.ad, coalesce(nullif(h.ad_soyad, ''), h.kad)));
  end if;

  /* ---------- ELÇİ TEKLİFİNE YANIT ---------- */
  if p_islem = 'elci_yanit' then
    select * into tk from oyun.dunya_elci_teklif where id = (v->>'teklif')::bigint and aday = p_user for update;
    if tk.id is null or tk.durum <> 'bekliyor' then raise exception 'Teklif bulunamadı ya da sonuçlanmış.'; end if;
    if tk.zaman < t - interval '72 hours' then update oyun.dunya_elci_teklif set durum = 'sure_doldu', cevap_zaman = t where id = tk.id; raise exception 'Teklifin süresi doldu.'; end if;
    select * into u from oyun.dunya_ulke where kod = tk.ulke;
    if not coalesce((v->>'kabul')::boolean, false) then
      update oyun.dunya_elci_teklif set durum = 'ret', cevap_zaman = t where id = tk.id;
      perform oyun.bildir(tk.teklif_eden, format('%s, %s Büyükelçiliği teklifini reddetti.', pr.kad, u.ad), t);
      return jsonb_build_object('tamam', true, 'mesaj', 'Teklifi reddettin.');
    end if;
    if oyun.yurutme_user() is distinct from tk.teklif_eden then
      update oyun.dunya_elci_teklif set durum = 'iptal', cevap_zaman = t where id = tk.id;
      raise exception 'Teklifi yapan Cumhurbaşkanı artık görevde değil; teklif düştü.';
    end if;
    if exists (select 1 from oyun.makamlar where tur = 'elci' and bakanlik = u.kod and bit is null) then raise exception '% Büyükelçiliği artık dolu.', u.ad; end if;
    if exists (select 1 from oyun.makamlar where user_id = p_user and bit is null) then
      raise exception 'Başka bir kamu görevin var; büyükelçi olmak için önce o görevden ayrılmalısın.';
    end if;
    insert into oyun.makamlar(tur, user_id, bakanlik, parti_id, kaynak, bas) values ('elci', p_user, u.kod, pr.parti_id, 'atama', t);
    update oyun.dunya_elci_teklif set durum = 'kabul', cevap_zaman = t where id = tk.id;
    update oyun.dunya_elci_teklif set durum = 'iptal', cevap_zaman = t where aday = p_user and durum = 'bekliyor';
    perform oyun.bildir(tk.teklif_eden, format('%s, %s Büyükelçiliği görevini kabul etti.', pr.kad, u.ad), t);
    perform oyun.dunya_haber_ekle(u.kod, 'elci', format('%s Büyükelçiliğine atama', u.ad), format('Cumhurbaşkanı kararıyla %s, %s Büyükelçisi olarak göreve başladı.', pr.kad, u.ad), '{}'::jsonb);
    perform oyun.olay('makam', format('%s, %s Büyükelçisi oldu.', pr.kad, u.ad), null, pr.parti_id, t);
    return jsonb_build_object('tamam', true, 'mesaj', format('%s Büyükelçisi olarak göreve başladın.', u.ad));
  end if;

  /* ---------- ELÇİYİ GÖREVDEN AL ---------- */
  if p_islem = 'elci_al' then
    if not (y->>'cb')::boolean then raise exception 'Büyükelçiyi Cumhurbaşkanı görevden alır.'; end if;
    select * into m from oyun.makamlar where tur = 'elci' and bakanlik = v->>'ulke' and bit is null limit 1;
    if m.id is null then raise exception 'Bu ülkede görevli büyükelçi yok.'; end if;
    perform oyun.makam_bitir(m.id, t, 'gorevden_alindi');
    perform oyun.dunya_haber_ekle(m.bakanlik, 'elci', format('%s Büyükelçisi görevden alındı', (select ad from oyun.dunya_ulke where kod = m.bakanlik)),
      format('Cumhurbaşkanı kararıyla %s, %s Büyükelçiliği görevinden alındı.', oyun.kad(m.user_id), (select ad from oyun.dunya_ulke where kod = m.bakanlik)), '{}'::jsonb);
    return jsonb_build_object('tamam', true, 'mesaj', 'Büyükelçi görevden alındı.');
  end if;

  /* ---------- ELÇİNİN KENDİ İŞLERİ ---------- */
  if p_islem in ('elci_istifa', 'elci_kultur', 'elci_ticaret', 'elci_rapor') then
    select * into m from oyun.makamlar where tur = 'elci' and user_id = p_user and bit is null limit 1;
    if m.id is null then raise exception 'Bu işlemi yalnız görevdeki büyükelçi yapabilir.'; end if;
    select * into u from oyun.dunya_ulke where kod = m.bakanlik for update;
    if p_islem = 'elci_istifa' then
      perform oyun.makam_bitir(m.id, t, 'istifa');
      perform oyun.bildir(oyun.yurutme_user(), format('%s, %s Büyükelçiliği görevinden istifa etti.', pr.kad, u.ad), t);
      return jsonb_build_object('tamam', true, 'mesaj', 'Büyükelçilik görevinden istifa ettin.');
    end if;
    select max(zaman) into son from oyun.dunya_elci_islem where ulke = u.kod and tur = p_islem;
    if son is not null and son > t - (case p_islem when 'elci_ticaret' then interval '48 hours' else interval '24 hours' end) then
      raise exception 'Bu işlem % tarihinden sonra yeniden yapılabilir.',
        to_char((son + case p_islem when 'elci_ticaret' then interval '48 hours' else interval '24 hours' end) at time zone 'Europe/Istanbul', 'DD.MM HH24:MI');
    end if;
    if p_islem = 'elci_kultur' then
      perform oyun.dunya_kasa_dus('disisleri', 0.1, 'etkinlik', format('%s''da Türk kültür haftası', u.ad));
      update oyun.dunya_ulke set iliski = oyun.sinir(iliski + 1.5, -100, 100), guven = oyun.sinir(guven + 0.5, 0, 100) where kod = u.kod;
      sonuc := '{"iliski": 1.5, "guven": 0.5}'::jsonb;
      metin := format('%s Büyükelçisi %s, %s''da Türk kültür haftası düzenledi. İlişki 1,5 puan arttı.', u.ad, pr.kad, u.ad);
      perform oyun.dunya_haber_ekle(u.kod, 'elci', format('%s''da Türk kültür haftası', u.ad), metin, sonuc);
    elsif p_islem = 'elci_ticaret' then
      perform oyun.dunya_kasa_dus('disisleri', 0.15, 'etkinlik', format('%s''ya ticaret heyeti', u.ad));
      update oyun.dunya_ulke set ticaret = oyun.sinir(ticaret + 3, 0, 100), iliski = oyun.sinir(iliski + 0.5, -100, 100) where kod = u.kod;
      sonuc := '{"ticaret": 3, "iliski": 0.5}'::jsonb;
      metin := format('%s Büyükelçisi %s, Türk iş insanlarından oluşan ticaret heyetini %s''da ağırladı. Ticaret 3 puan arttı.', u.ad, pr.kad, u.ad);
      perform oyun.dunya_haber_ekle(u.kod, 'elci', format('%s''da Türk ticaret heyeti', u.ad), metin, sonuc);
    else
      update oyun.dunya_ulke set guven = oyun.sinir(guven + 1, 0, 100) where kod = u.kod;
      sonuc := '{"guven": 1}'::jsonb;
      mt := nullif(oyun.metin_temizle(coalesce(v->>'metin', ''), 600), '');
      metin := format('%s Büyükelçiliği durum raporu (%s): ilişki %s, gerilim %s, güven %s, ticaret %s.%s', u.ad, pr.kad, round(u.iliski), round(u.gerilim), round(u.guven + 1), round(u.ticaret),
                      coalesce(' Not: ' || mt, ''));
      for bk in select distinct x from (select oyun.yurutme_user() x union all select user_id from oyun.makamlar where tur = 'bakan' and bakanlik = 'disisleri' and bit is null) z where x is not null loop
        perform oyun.bildir(bk, metin, t);
      end loop;
    end if;
    insert into oyun.dunya_elci_islem(user_id, ulke, tur, zaman, metin, sonuc) values (p_user, u.kod, p_islem, t, mt, sonuc);
    perform oyun.kidem_ekle(p_user, 'elci_gorev');
    perform oyun.dunya_endeks_hesapla(); perform oyun.dunya_onbellek_yap();
    return jsonb_build_object('tamam', true, 'mesaj', case p_islem when 'elci_rapor' then 'Rapor Cumhurbaşkanı ve Dışişleri Bakanına iletildi. Güven 1 puan arttı.' else metin end);
  end if;

  raise exception 'Bilinmeyen işlem.';
end $$;

create or replace function public.dunya_islem(p_islem text, p_veri jsonb default '{}'::jsonb)
returns jsonb language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller := oyun.profilim(); v jsonb := coalesce(p_veri, '{}'::jsonb);
begin
  if p.id is null then raise exception 'Giriş yapmalısın.'; end if;
  if jsonb_typeof(v) <> 'object' then raise exception 'Veri hatalı.'; end if;
  if coalesce(p.yasakli, false) then raise exception 'Hesabın kısıtlı olduğu için bu işlemi yapamazsın.'; end if;
  if p_islem in ('anlasma', 'elci_aday', 'elci_ata', 'elci_yanit', 'elci_al', 'elci_istifa', 'elci_kultur', 'elci_ticaret', 'elci_rapor') then
    return oyun.dunya_islem2(p.id, coalesce(p.yonetici, false), p_islem, v);
  end if;
  return oyun.dunya_islem_yap(p.id, coalesce(p.yonetici, false), p_islem, v);
end $function$;

/* ---------------------------------------------------------------- durum ekranı */
create or replace function public.dunya_durum()
returns jsonb language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller := oyun.profilim(); a oyun.dunya_ayar; v jsonb; y jsonb; t timestamptz := oyun.simdi();
begin
  select * into a from oyun.dunya_ayar where id;
  if not a.aktif and not coalesce(p.yonetici, false) then return jsonb_build_object('aktif', false); end if;
  v := a.onbellek;
  if v is null or a.onbellek_zaman is null or a.onbellek_zaman < now() - interval '10 minutes' then v := oyun.dunya_onbellek_yap(); end if;
  y := oyun.dunya_yetki(p.id);
  return v || jsonb_build_object('aktif', a.aktif, 'yonetici', coalesce(p.yonetici, false), 'simdi', now(), 'yetki', y,
    'kasa', case when (y->>'dis_bakan')::boolean or (y->>'sav_bakan')::boolean or (y->>'dis_yrd')::boolean or (y->>'sav_yrd')::boolean or (y->>'cb')::boolean
                 then jsonb_build_object('disisleri', (select round(kasa, 1) from oyun.bakanlik_kasa where kod = 'disisleri'),
                                         'savunma', (select round(kasa, 1) from oyun.bakanlik_kasa where kod = 'savunma')) end,
    'bugun_diplomasi', (select count(*) from oyun.dunya_islem where bakanlik = 'disisleri' and tur in ('ziyaret','agirlama','nota','cagri') and zaman > now() - interval '24 hours'),
    'tatbikat_son', (select coalesce(jsonb_object_agg(tq, z), '{}'::jsonb) from (select sonuc->>'tatbikat' tq, max(zaman) z from oyun.dunya_islem where tur = 'tatbikat' group by 1) q),
    'anlasma_turleri', (select coalesce(jsonb_agg(to_jsonb(atr) order by atr.sira), '[]'::jsonb) from oyun.dunya_anlasma_tur atr),
    'anlasmalar', (select coalesce(jsonb_agg(jsonb_build_object('id', an.id, 'ulke', an.ulke, 'tur', an.tur, 'durum', an.durum, 'gunluk', an.gunluk,
                     'zaman', an.zaman, 'yururluk', an.yururluk, 'bitis', an.bitis, 'kanun_id', an.kanun_id, 'sonuc', an.sonuc, 'imzalayan', oyun.kad(an.imzalayan),
                     'kanun_durum', (select durum from oyun.kanunlar where id = an.kanun_id)) order by an.zaman desc), '[]'::jsonb)
                   from (select * from oyun.dunya_anlasma where durum in ('mecliste','yururlukte') or zaman > now() - interval '14 days' order by zaman desc limit 40) an),
    'anlasma_gunluk', oyun.dunya_anlasma_gunluk(),
    'elciler', (select coalesce(jsonb_object_agg(mk.bakanlik, jsonb_build_object('kad', oyun.kad(mk.user_id), 'ad', coalesce(nullif(pf.ad_soyad, ''), pf.kad), 'bas', mk.bas)), '{}'::jsonb)
                from oyun.makamlar mk join oyun.profiller pf on pf.id = mk.user_id where mk.tur = 'elci' and mk.bit is null),
    'elci_maas', round(oyun.makam_maasi('elci', null)),
    'benim_elci', (select jsonb_build_object('ulke', mk.bakanlik, 'bas', mk.bas,
                     'son', (select coalesce(jsonb_object_agg(ei.tur, ei.z), '{}'::jsonb) from (select tur, max(zaman) z from oyun.dunya_elci_islem where ulke = mk.bakanlik group by 1) ei))
                   from oyun.makamlar mk where mk.tur = 'elci' and mk.user_id = p.id and mk.bit is null limit 1),
    'elci_tekliflerim', (select coalesce(jsonb_agg(jsonb_build_object('id', tk.id, 'ulke', tk.ulke, 'teklif_eden', oyun.kad(tk.teklif_eden), 'zaman', tk.zaman)), '[]'::jsonb)
                         from oyun.dunya_elci_teklif tk where tk.aday = p.id and tk.durum = 'bekliyor' and tk.zaman > t - interval '72 hours'),
    'elci_bekleyen', case when (y->>'cb')::boolean then (select coalesce(jsonb_object_agg(tk.ulke, jsonb_build_object('aday', oyun.kad(tk.aday), 'zaman', tk.zaman)), '{}'::jsonb)
                         from oyun.dunya_elci_teklif tk where tk.durum = 'bekliyor' and tk.zaman > t - interval '72 hours') end);
end $function$;

/* ---------------------------------------------------------------- günlük gelir + süre bitişi */
do $do$
declare d text;
begin
  d := pg_get_functiondef('oyun.dunya_tick(boolean)'::regprocedure);
  if strpos(d, '/*ANLASMA*/') = 0 then
    if strpos(d, $q$'hazine', round(oyun.dunya_hazine_gunluk() / 2, 4), /*DUNYA_ULKE_KATKI*/$q$) = 0 then raise exception 'dunya_tick: hazine satırı bulunamadı'; end if;
    execute replace(d, $q$'hazine', round(oyun.dunya_hazine_gunluk() / 2, 4), /*DUNYA_ULKE_KATKI*/$q$,
                       $q$'hazine', round((oyun.dunya_hazine_gunluk() + oyun.dunya_anlasma_gunluk()) / 2, 4), /*DUNYA_ULKE_KATKI*/ /*ANLASMA*/$q$);
  end if;
  d := pg_get_functiondef('oyun.dunya_onbellek_yap()'::regprocedure);
  if strpos(d, '/*ANLASMA*/') = 0 then
    if strpos(d, $q$'hazine_gunluk', round(oyun.dunya_hazine_gunluk(), 2), /*DUNYA_ULKE_KATKI*/$q$) = 0 then raise exception 'dunya_onbellek_yap: satır bulunamadı'; end if;
    d := replace(d, $q$'hazine_gunluk', round(oyun.dunya_hazine_gunluk(), 2), /*DUNYA_ULKE_KATKI*/$q$,
                    $q$'hazine_gunluk', round(oyun.dunya_hazine_gunluk() + oyun.dunya_anlasma_gunluk(), 2), /*DUNYA_ULKE_KATKI*/ /*ANLASMA*/
    'ulke_gunluk', round(oyun.dunya_hazine_gunluk(), 2), 'anlasma_gunluk', round(oyun.dunya_anlasma_gunluk(), 2),$q$);
    d := replace(d, $q$'katki', round(oyun.dunya_ulke_katki(u.kod), 2),$q$,
                    $q$'katki', round(oyun.dunya_ulke_katki(u.kod), 2),
        'anlasma_katki', (select round(coalesce(sum(an.gunluk), 0), 2) from oyun.dunya_anlasma an where an.ulke = u.kod and an.durum = 'yururlukte'),
        'anlasmalar', (select coalesce(jsonb_agg(an.tur), '[]'::jsonb) from oyun.dunya_anlasma an where an.ulke = u.kod and an.durum = 'yururlukte'),$q$);
    execute d;
  end if;
end $do$;

create or replace function oyun.dunya_anlasma_tick()
returns int language plpgsql set search_path to '' as $$
declare r record; n int := 0; tt oyun.dunya_anlasma_tur; u oyun.dunya_ulke; kd text; gun text := to_char(now() at time zone 'Europe/Istanbul', 'YYYY-MM-DD');
begin
  if not pg_try_advisory_xact_lock(hashtext('oyun.dunya_anlasma_tick')) then return 0; end if;
  -- süresi biten anlaşmalar
  for r in select * from oyun.dunya_anlasma where durum = 'yururlukte' and bitis <= now() for update loop
    select * into tt from oyun.dunya_anlasma_tur where kod = r.tur; select * into u from oyun.dunya_ulke where kod = r.ulke;
    update oyun.dunya_anlasma set durum = 'sona_erdi' where id = r.id;
    perform oyun.dunya_haber_ekle(r.ulke, 'anlasma_bitti', format('%s ile %s sona erdi', u.ad, lower(tt.ad)),
      format('%s ile %s''nın %s günlük süresi doldu. Dışişleri Bakanı anlaşmayı yeniden imzalayıp Meclis''e sunabilir.', u.ad, lower(tt.ad), tt.sure_gun), '{}'::jsonb);
    if r.imzalayan is not null then perform oyun.bildir(r.imzalayan, format('%s ile %s sona erdi; yeniden imzalayabilirsin.', u.ad, lower(tt.ad))); end if;
    n := n + 1;
  end loop;
  -- tetikleyici kaçırdıysa (güvenlik ağı): Meclis'te bekleyen ama kanunu sonuçlanmış anlaşmalar
  for r in select an.id, k.durum kd from oyun.dunya_anlasma an join oyun.kanunlar k on k.id = an.kanun_id where an.durum = 'mecliste'
           and k.durum in ('yururlukte','ret','dustu','kaduk','geri_cekildi','aym_iptal') loop
    if r.kd = 'yururlukte' then perform oyun.dunya_anlasma_yururluk(r.id); else perform oyun.dunya_anlasma_ret(r.id, 'Meclis onaylamadı'); end if;
    n := n + 1;
  end loop;
  -- büyükelçinin günlük sessiz katkısı: son 3 günde oyuna giren elçinin ülkesinde ilişki her gün +0,3
  if oyun.dunya_aktif() and coalesce((select p->>'elci_pasif_gun' from oyun.dunya_ayar where id), '') <> gun
     and extract(hour from now() at time zone 'Europe/Istanbul') >= 4 then
    update oyun.dunya_ulke du set iliski = oyun.sinir(du.iliski + 0.3, -100, 100)
      where exists (select 1 from oyun.makamlar mk join oyun.profiller pf on pf.id = mk.user_id
                    where mk.tur = 'elci' and mk.bit is null and mk.bakanlik = du.kod and pf.son_gorulme > now() - interval '3 days');
    update oyun.dunya_ayar set p = p || jsonb_build_object('elci_pasif_gun', gun) where id;
  end if;
  -- süresi dolan elçi teklifleri
  update oyun.dunya_elci_teklif set durum = 'sure_doldu', cevap_zaman = now() where durum = 'bekliyor' and zaman < now() - interval '72 hours';
  if n > 0 then perform oyun.dunya_endeks_hesapla(); perform oyun.dunya_onbellek_yap(); end if;
  return n;
end $$;

do $do$
begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') and not exists (select 1 from cron.job where jobname = 'dunya-anlasma') then
    perform cron.schedule('dunya-anlasma', '7-59/15 * * * *', 'select oyun.dunya_anlasma_tick()');
  end if;
end $do$;

/* ---------------------------------------------------------------- 2) SAVUNMA İHALELERİ */
alter table oyun.kamu_ihale_proje add column if not exists sektorler text[] not null default '{insaat}';
alter table oyun.kamu_ihale_proje add column if not exists hazirlik numeric not null default 0;
insert into oyun.kamu_ihale_proje(kod, ad, kurum, bakanlik, carpan, sure_gun, gelisim, memnuniyet, deneyim, aciklama, sira, sektorler, hazirlik) values
 ('zirhli_arac', 'Zırhlı araç üretimi', 'bakanlik', 'savunma', 6, 4, 1.5, 0, 0, 'Kara kuvvetleri için zırhlı araç. Sanayi şirketleri üretir; ordunun hazırlığı +4.', 22, '{sanayi}', 4),
 ('iha', 'İnsansız hava aracı (İHA) üretimi', 'bakanlik', 'savunma', 8, 5, 2, 1, 1, 'Yerli İHA programı. Sanayi ve bilişim şirketleri girebilir, en az bir teslim edilmiş iş ister; ordunun hazırlığı +6.', 23, '{sanayi,teknoloji}', 6),
 ('siber', 'Siber güvenlik ve komuta yazılımı', 'bakanlik', 'savunma', 4, 3, 1, 0, 0, 'Ordunun haberleşme ve siber savunma yazılımı. Bilişim şirketleri yapar; ordunun hazırlığı +3.', 24, '{teknoloji}', 3),
 ('muhimmat', 'Mühimmat ve teçhizat üretimi', 'bakanlik', 'savunma', 5, 3, 1, 0, 0, 'Askerî teçhizat ve mühimmat. Sanayi şirketleri üretir; ordunun hazırlığı +4.', 25, '{sanayi}', 4)
on conflict (kod) do nothing;
update oyun.kamu_ihale_proje set hazirlik = 2, aciklama = 'Garnizon ve lojman yenileme; ordunun hazırlığı +2.' where kod = 'kisla' and hazirlik = 0;

create or replace function oyun.ihale_sektor_yazi(p text[])
returns text language sql immutable set search_path to '' as $$
  select coalesce(string_agg(case s when 'insaat' then 'inşaat' when 'sanayi' then 'sanayi' when 'teknoloji' then 'bilişim' else s end, ' ve '), 'inşaat')
  from unnest(coalesce(p, '{insaat}')) s
$$;

do $do$
declare d text;
begin
  -- teklif: sektör kontrolü projeden
  d := pg_get_functiondef('public.ihale_teklif(bigint,bigint,numeric)'::regprocedure);
  if strpos(d, 'ihale_sektor_yazi') = 0 then
    if strpos(d, $q$  if s.id is null or not s.aktif or s.sektor <> 'insaat' then raise exception 'Kamu ihalelerine yalnız inşaat şirketleri girebilir.'; end if;$q$) = 0 then
      raise exception 'ihale_teklif: sektör satırı bulunamadı'; end if;
    d := replace(d, $q$  if s.id is null or not s.aktif or s.sektor <> 'insaat' then raise exception 'Kamu ihalelerine yalnız inşaat şirketleri girebilir.'; end if;$q$,
      $q$  select * into pr from oyun.kamu_ihale_proje where kod = x.proje;
  if s.id is null or not s.aktif or not (s.sektor = any(coalesce(pr.sektorler, '{insaat}'))) then raise exception 'Bu ihaleye yalnız % şirketleri girebilir.', oyun.ihale_sektor_yazi(pr.sektorler); end if;$q$);
    execute d;
  end if;
  -- tick: sektör + hazırlık
  d := pg_get_functiondef('oyun.ihale_tick()'::regprocedure);
  if strpos(d, 'IHALE_SEKTOR') = 0 then
    if strpos(d, $q$continue when not b.aktif or b.sektor <> 'insaat' or b.kasa < v_mal;$q$) = 0 then raise exception 'ihale_tick: sektör satırı bulunamadı'; end if;
    d := replace(d, $q$continue when not b.aktif or b.sektor <> 'insaat' or b.kasa < v_mal;$q$,
                    $q$continue when not b.aktif or not (b.sektor = any(coalesce(pr.sektorler, '{insaat}'))) or b.kasa < v_mal; /*IHALE_SEKTOR*/$q$);
    if strpos(d, $q$      memnuniyet = oyun.sinir(memnuniyet + pr.memnuniyet * carp, 0, 100) where il_id = x.il_id;$q$) = 0 then raise exception 'ihale_tick: teslim satırı bulunamadı'; end if;
    d := replace(d, $q$      memnuniyet = oyun.sinir(memnuniyet + pr.memnuniyet * carp, 0, 100) where il_id = x.il_id;$q$,
                    $q$      memnuniyet = oyun.sinir(memnuniyet + pr.memnuniyet * carp, 0, 100) where il_id = x.il_id;
    if coalesce(pr.hazirlik, 0) <> 0 then
      update oyun.dunya_ayar set hazirlik = oyun.sinir(hazirlik + pr.hazirlik * carp, 0, 100) where id;
    end if;$q$);
    execute d;
  end if;
  -- ihale_json: sektörler, hazırlık, teklif verebileceğim şirketler
  d := pg_get_functiondef('oyun.ihale_json(oyun.kamu_ihale,uuid)'::regprocedure);
  if strpos(d, 'uygun_sirketlerim') = 0 then
    d := replace(d, $q$    'gelisim', pr.gelisim, 'memnuniyet', pr.memnuniyet,$q$,
      $q$    'gelisim', pr.gelisim, 'memnuniyet', pr.memnuniyet, 'sektorler', pr.sektorler, 'sektor_yazi', oyun.ihale_sektor_yazi(pr.sektorler), 'hazirlik', pr.hazirlik,
    'uygun_sirketlerim', case when x.durum = 'acik' then coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'ad', s.ad, 'kasa', round(oyun.kasa_goster('sirket', s.id, s.kasa)),
          'deneyim', coalesce(d.is_sayisi, 0), 'yasak_bit', case when d.yasak_bit > now() then d.yasak_bit end))
        from oyun.sirketler s left join oyun.sirket_deneyim d on d.sirket_id = s.id
        where s.id in (select so.sirket_id from oyun.sirket_ortaklari so where so.user_id = u)
          and s.sektor = any(coalesce(pr.sektorler, '{insaat}')) and s.aktif and oyun.sirket_yonetici_mi(s.id, u)), '[]'::jsonb) end,$q$);
    if strpos(d, 'uygun_sirketlerim') = 0 then raise exception 'ihale_json: değişiklik uygulanamadı'; end if;
    execute d;
  end if;
  -- ihale_ekrani: eski uygulamalar için şirket listesi sanayi ve bilişimi de içersin
  d := pg_get_functiondef('public.ihale_ekrani()'::regprocedure);
  if strpos(d, 'IHALE_SEKTOR') = 0 then
    if strpos(d, $q$where s.sektor = 'insaat' and s.aktif and oyun.sirket_yonetici_mi(s.id, p.id)$q$) = 0 then raise exception 'ihale_ekrani: satır bulunamadı'; end if;
    d := replace(d, $q$where s.sektor = 'insaat' and s.aktif and oyun.sirket_yonetici_mi(s.id, p.id)$q$,
                    $q$where s.sektor in ('insaat', 'sanayi', 'teknoloji') and s.aktif and oyun.sirket_yonetici_mi(s.id, p.id) /*IHALE_SEKTOR*/$q$);
    execute d;
  end if;
end $do$;

select oyun.dunya_onbellek_yap();

/* ---------------------------------------------------------------- canlıda uygulanırken eklenen düzeltmeler */
-- makamlar.tur listesine 'elci' (liste yalnız genişler)
alter table oyun.makamlar drop constraint if exists makamlar_tur_check;
alter table oyun.makamlar add constraint makamlar_tur_check
  check (tur in ('mv','bel','cb','bakan','tbmm','bskv','grup_bskv','cb_yardimcisi','hukumet_sozcu','cb_sozcu','elci'));

-- Türkçe küçük harf (İ → i)
create or replace function oyun.tr_kucuk(p text)
returns text language sql immutable set search_path to '' as $$ select lower(replace(replace(p, 'İ', 'i'), 'I', 'ı')) $$;

do $do$
declare d text; f text;
begin
  -- Anlaşma onay kanunları Cumhurbaşkanlığınca sunulur: vekil kotası / 48 saat beklemesi uygulanmaz.
  d := pg_get_functiondef('oyun.kanun_teklif_denetim()'::regprocedure);
  if strpos(d, 'DUNYA_ANLASMA_MUAF') = 0 then
    d := replace(d, $q$  if new.teklif_eden is null then return new; end if;$q$,
                    $q$  if new.teklif_eden is null then return new; end if;
  if coalesce(new.veri, '{}'::jsonb) ? 'dunya_anlasma' then return new; end if; /*DUNYA_ANLASMA_MUAF*/$q$);
    execute d;
  end if;
  -- kanunlar.teklif_eden boş olamaz: anlaşma kanunu imzalayanla birlikte yazılır
  d := pg_get_functiondef('oyun.dunya_islem2(uuid,boolean,text,jsonb)'::regprocedure);
  d := replace(d, $q$jsonb_build_object('dunya_anlasma', aid, 'ulke', u.kod, 'anlasma_tur', tt.kod), null, null, t,$q$,
                  $q$jsonb_build_object('dunya_anlasma', aid, 'ulke', u.kod, 'anlasma_tur', tt.kod), p_user, pr.parti_id, t,$q$);
  d := replace(d, $q$    update oyun.kanunlar set teklif_eden = p_user, teklif_parti = pr.parti_id where id = kid;
$q$, '');
  d := replace(d, 'lower(tt.ad)', 'oyun.tr_kucuk(tt.ad)');
  execute d;
  foreach f in array array['oyun.dunya_anlasma_yururluk(bigint)', 'oyun.dunya_anlasma_ret(bigint,text)', 'oyun.dunya_anlasma_tick()'] loop
    d := pg_get_functiondef(f::regprocedure);
    if strpos(d, 'lower(tt.ad)') > 0 then execute replace(d, 'lower(tt.ad)', 'oyun.tr_kucuk(tt.ad)'); end if;
  end loop;
  -- ülke önbelleğine sektörler ve ağırlık (ekranda anlaşma uygunluğu için)
  d := pg_get_functiondef('oyun.dunya_onbellek_yap()'::regprocedure);
  if strpos(d, '''agirlik'', u.agirlik') = 0 then
    execute replace(d, $q$'katki', round(oyun.dunya_ulke_katki(u.kod), 2),$q$,
                       $q$'katki', round(oyun.dunya_ulke_katki(u.kod), 2), 'sektorler', to_jsonb(u.sektorler), 'agirlik', u.agirlik,$q$);
  end if;
end $do$;
select oyun.dunya_onbellek_yap();
