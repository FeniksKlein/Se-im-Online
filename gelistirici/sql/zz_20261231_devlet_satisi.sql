-- 31.12.2026 · DEVLET SATIŞI (Ercan: "ihale gibi satmak mı" → "Tamam yap"). Bütün ortakları kalıcı engelli ya da hesabını silmiş şirket devlete kalır, açık artırmayla satılır.
-- Kural: 7 gün bekleme · önce borç ve kasa fazlası · taban 1. tur değerin %70'i, 2. tur %50'si, HİÇBİR ZAMAN tasfiye değerinin altında değil (alıp kapatarak kazanç olmasın)
--        · her gün 20.00'de en çok 5 şirket, 24 saat · kişi başı 30 günde 1 · şirket hakkı dolu ya da eski sahiple bağlantılı oyuncu alamaz · 2. turda da satılmazsa şirket kapanır.
-- Para: eski sahibin oyuncu bankasına açık kredisi önce ödenir, kalanı Hazine'ye. Sahip geri dönerse satış iptal olur, alınan kasa şirkete döner.
-- 45 pasif oyuncunun şirketi KAPSAM DIŞI: hesabı açık olan kimsenin şirketine dokunulmaz.
-- Açma/kapama: Canlı Oyun Yönetimi › "Devlet Satışı". Kapalıyken yeni satış açılmaz ve teklif alınmaz; açık olanlar süresinde sonuçlanır. İstemci: www/devlet_satisi.js (window.DVS)
create table if not exists oyun.dvs_ayar(id boolean primary key default true check (id), gunluk int not null default 5, saat int not null default 20, sure_saat int not null default 24,
  bekleme_saat int not null default 168, taban1 numeric not null default 0.70, taban2 numeric not null default 0.50, kisi_gun int not null default 30);
insert into oyun.dvs_ayar(id) values (true) on conflict (id) do nothing;
-- ilk: sahipsiz kaldığı an · bekle: yönetim kararı beklenen şirket, sıraya girmez · alinan: Hazine'ye geçen kasa fazlası (sahip dönerse geri verilir)
create table if not exists oyun.dvs_takip(sirket_id bigint primary key references oyun.sirketler(id) on delete cascade, ilk timestamptz not null, tur int not null default 1 check (tur in (1, 2)), alinan numeric not null default 0, bekle boolean not null default false, not_ text);
create table if not exists oyun.dvs_lot(id bigint generated always as identity primary key, sirket_id bigint not null references oyun.sirketler(id) on delete cascade, ad text not null, tur int not null, deger numeric not null, taban numeric not null check (taban >= 1000),
  bas timestamptz not null, ilk_bit timestamptz not null, bit timestamptz not null, durum text not null default 'acik' check (durum in ('acik','satildi','satilmadi','iptal')), en_yuksek numeric, lider uuid references oyun.profiller(id), teklif_sayisi int not null default 0,
  kapanis timestamptz, sahipler jsonb not null, bilgi jsonb not null, sonuc jsonb);
create unique index if not exists dvs_lot_tek_acik on oyun.dvs_lot(sirket_id) where durum = 'acik';
create index if not exists dvs_lot_durum on oyun.dvs_lot(durum, bit);
create index if not exists dvs_lot_lider on oyun.dvs_lot(lider) where lider is not null;
create table if not exists oyun.dvs_teklif(id bigint generated always as identity primary key, lot_id bigint not null references oyun.dvs_lot(id) on delete cascade, kim uuid not null references oyun.profiller(id), tutar numeric not null check (tutar > 0), zaman timestamptz not null, durum text not null default 'lider' check (durum in ('lider','gecildi','kazandi','iade')));
create index if not exists dvs_teklif_lot on oyun.dvs_teklif(lot_id, id desc);
create table if not exists oyun.dvs_kapanan(sirket_id bigint primary key references oyun.sirketler(id) on delete cascade, ad text, tutar numeric, bankaya numeric, neden text, zaman timestamptz);
insert into oyun.uzaktan_modul_ayar(kod, ad, acik, aciklama) values ('devlet_satisi', 'Devlet Satışı', false, 'Sahipsiz kalan şirketlerin açık artırmayla satışı. Kapatılınca ekran görünmez, yeni satış açılmaz; açık artırmadakiler süresinde sonuçlanır.') on conflict (kod) do nothing;

-- Sahipsiz: şirkette payı olan herkes kalıcı olarak dışarıda. Banka ve halka açık şirket bu yoldan satılmaz.
create or replace function oyun.dvs_sahipsiz(p_sirket bigint) returns boolean language sql stable set search_path = '' as $f$
  select exists (select 1 from oyun.sirketler s where s.id = p_sirket and s.aktif and s.sektor <> 'banka' and not coalesce(s.halka_acik, false))
     and exists (select 1 from oyun.sirket_ortaklari o where o.sirket_id = p_sirket)
     and not exists (select 1 from oyun.sirket_ortaklari o where o.sirket_id = p_sirket and not oyun.kalici_disarida(o.user_id, 0))
$f$;

-- Dönmesi için bırakılan para: son 7 günün giderinden 3 günlük pay, en az 50.000 ₺
create or replace function oyun.dvs_isletme_parasi(p_sirket bigint, t timestamptz) returns numeric language sql stable set search_path = '' as $f$
  select greatest(50000, ceil(coalesce(sum(h.faaliyet_gider), 0) * 3 / 7 / 1000) * 1000) from oyun.sirket_hareket h where h.sirket_id = p_sirket and h.zaman > t - interval '7 days'
$f$;

-- Değer: oyunun şirket değeri; satılmış dairelerin maliyeti ve arsa payı sayılmaz (sirket_defter onu da varlık yazar) ve tasfiyede elde edilecek tutarın altına inmez
create or replace function oyun.dvs_deger(p_sirket bigint) returns numeric language sql stable set search_path = '' as $f$
  with x as (select oyun.sirket_defter(p_sirket)
      - coalesce((select sum((y.maliyet + coalesce(ar.fiyat, 0)) * b.satilan / b.n) from oyun.eko_yapilar y left join oyun.eko_arsalar ar on ar.id = y.arsa_id and ar.sahibi_sirket = p_sirket join lateral (select count(*)::numeric n, count(*) filter (where b.sahibi is not null or b.satildi is not null) satilan from oyun.eko_bolumler b where b.yapi_id = y.id) b on b.n > 0 where y.sirket_id = p_sirket), 0) d,
      oyun.sirket_kar7(p_sirket) k, (oyun.sm_tasfiye_hesap(p_sirket)->>'ham')::numeric ham)
  select round(greatest(ham, d * 0.5, d + case when k > 0 then k * 10 * (1 - oyun.sokak_piyasa_riski()) else k * 3 end, 0)) from x
$f$;

-- Eski sahiple bağlantı: aynı telefon, aynı internet (son 30 gün), davet bağı ya da bu şirketi ona bedelsiz devretmiş olmak
create or replace function oyun.dvs_bagli(p_sahipler jsonb, p_sirket bigint, u uuid) returns boolean language sql stable set search_path = '' as $f$
  select exists (select 1 from jsonb_array_elements(p_sahipler) j cross join lateral (select (j->>'user')::uuid o) q where q.o = u or oyun.bagli_hesap_mi(q.o, u)
       or exists (select 1 from oyun.davet d where (d.davet_eden = q.o and d.davet_edilen = u) or (d.davet_eden = u and d.davet_edilen = q.o))
       or exists (select 1 from oyun.oturumlar a join oyun.oturumlar b on b.ip = a.ip where a.user_id = q.o and b.user_id = u and coalesce(a.ip, '') <> '' and a.son > oyun.simdi() - interval '30 days' and b.son > oyun.simdi() - interval '30 days'))
    or exists (select 1 from oyun.ortak_sirket_devir d where d.sirket_id = p_sirket and d.satici = u and d.durum = 'kabul' and d.bedel = 0)
$f$;

-- Neden teklif veremez? null = verebilir
create or replace function oyun.dvs_engel(p_lot bigint, u uuid) returns text language plpgsql stable set search_path = '' as $f$
declare l oyun.dvs_lot; a oyun.dvs_ayar; h jsonb;
begin
  select * into l from oyun.dvs_lot where id = p_lot; select * into a from oyun.dvs_ayar;
  if exists (select 1 from oyun.dvs_lot x where x.id <> l.id and x.lider = u and x.durum = 'acik') then return 'Şu an başka bir şirkette en yüksek teklif sende. Aynı anda yalnız bir şirkete teklif verebilirsin.'; end if;
  if exists (select 1 from oyun.dvs_lot x where x.lider = u and x.durum = 'satildi' and x.kapanis > oyun.simdi() - make_interval(days => a.kisi_gun)) then return format('Devlet satışından son %s gün içinde bir şirket aldın. Kişi başı bir şirket alınabilir.', a.kisi_gun); end if;
  if exists (select 1 from oyun.dvs_lot x where x.lider is not null and x.lider <> u and (x.durum = 'acik' or (x.durum = 'satildi' and x.kapanis > oyun.simdi() - make_interval(days => a.kisi_gun))) and oyun.bagli_hesap_mi(x.lider, u)) then return 'Aynı telefonu kullanan başka bir hesap bu satıştan şirket aldı ya da teklifte. Bir telefondan bir şirket alınabilir.'; end if;
  if oyun.dvs_bagli(l.sahipler, l.sirket_id, u) then return 'Bu şirketin eski sahibiyle bağlantın göründüğü için teklif veremezsin.'; end if;
  if not exists (select 1 from oyun.profiller where id = u and coalesce(yonetici, false)) then
    h := oyun.sirket_hakki(u);
    if (h->>'kullanilan')::int >= (h->>'hak')::int then return format('Şirket hakkın dolu (%s/%s).%s', h->>'kullanilan', h->>'hak', case when h->>'sonraki_ad' is not null then format(' %s kıdeme ulaşıp "%s" olunca hakkın %s şirkete çıkar.', h->>'sonraki_esik', h->>'sonraki_ad', h->>'sonraki_hak') else '' end); end if;
  end if;
  return null;
end $f$;

create or replace function oyun.dvs_en_az(l oyun.dvs_lot) returns numeric language sql immutable set search_path = '' as $f$
  select case when l.lider is null then l.taban else l.en_yuksek + greatest(1000, ceil(l.en_yuksek * 0.03 / 1000) * 1000) end
$f$;

create or replace function oyun.dvs_hazine(p_tl numeric, p_kalem text, p_not text) returns void language plpgsql set search_path = '' as $f$
begin if coalesce(p_tl, 0) <> 0 then perform oyun.hazine_kaydet(p_kalem, p_tl / oyun.pazar_tl_milyar(), p_not); end if; end $f$;

-- Eski sahiplerin oyuncu bankalarına açık kredileri, payına düşen paradan ödenir. Ödenen toplam döner.
create or replace function oyun.dvs_banka_ode(p_sahipler jsonb, p_havuz numeric, p_ad text, t timestamptz) returns numeric language plpgsql set search_path = '' as $f$
declare r record; k oyun.oyb_kredi; v_kal numeric; v_od numeric; v_ana numeric; v_top numeric := 0;
begin
  for r in select (j->>'user')::uuid u, (j->>'pay')::numeric pay from jsonb_array_elements(p_sahipler) j order by 1 loop
    v_kal := floor(greatest(0, p_havuz) * r.pay / 100);
    for k in select * from oyun.oyb_kredi x where x.borclu = r.u and x.durum = 'aktif' and x.kalan > 0 order by x.id for update loop
      v_od := least(v_kal, k.kalan); exit when v_od < 1;
      update oyun.sirketler set kasa = kasa + v_od where id = k.banka_id and aktif; continue when not found;
      v_ana := least(v_od, greatest(0, k.anapara - k.anapara_odendi));
      update oyun.oyb_kredi set kalan = round(k.kalan - v_od, 2), anapara_odendi = anapara_odendi + v_ana, durum = case when k.kalan - v_od <= 0 then 'odendi' else 'aktif' end, kapanis = case when k.kalan - v_od <= 0 then t end where id = k.id;
      insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama) values (k.banka_id, t, v_od - v_ana, format('Oyuncu kredisi #%s: %s ₺ devlet satışından tahsil edildi (%s), faiz geliri', k.id, oyun.tl(v_od), p_ad));
      perform oyun.bildir(o.user_id, format('Devlet satışı: %s ödenirken bankanın #%s numaralı kredi alacağından %s ₺ tahsil edilip banka kasasına yatırıldı.', p_ad, k.id, oyun.tl(v_od)), t) from oyun.sirket_ortaklari o where o.sirket_id = k.banka_id and o.pay >= 50;
      v_kal := v_kal - v_od; v_top := v_top + v_od;
    end loop;
  end loop;
  return v_top;
end $f$;

-- Satışa çıkarma: borç kapat, kasa fazlasını al, değer biç, artırmayı aç
create or replace function oyun.dvs_lot_ac(p_sirket bigint) returns bigint language plpgsql security definer set search_path = '' as $f$
declare a oyun.dvs_ayar; tk oyun.dvs_takip; s oyun.sirketler; k oyun.yatirim_kredisi; ek jsonb; t timestamptz := oyun.simdi(); v_birak numeric; v_fazla numeric; v_deger numeric; v_ham numeric; v_taban numeric; v_id bigint; v_son timestamptz;
begin
  perform pg_advisory_xact_lock(98763, hashtext(p_sirket::text));
  select * into a from oyun.dvs_ayar; select * into tk from oyun.dvs_takip where sirket_id = p_sirket for update; select * into s from oyun.sirketler where id = p_sirket for update;
  if tk.sirket_id is null or tk.bekle or not oyun.dvs_sahipsiz(p_sirket) then return null; end if;
  if exists (select 1 from oyun.icra_haciz_yeni x where x.varlik_id = p_sirket and (x.tur like 'sirket%' or x.tur = 'hisse') and x.durum not in ('satildi','kaldirildi','iptal','tamamlandi','kapandi'))
     or exists (select 1 from oyun.oyb_icra_haciz x where x.varlik_id = p_sirket and (x.tur like 'sirket%' or x.tur = 'hisse') and x.durum not in ('satildi','kaldirildi','iptal','tamamlandi','kapandi')) then return null; end if; -- hacizli şirkette önce icra sonuçlanır
  v_birak := oyun.dvs_isletme_parasi(s.id, t);
  for k in select * from oyun.yatirim_kredisi x where x.sirket_id = s.id and x.durum <> 'kapandi' order by x.id for update loop
    ek := oyun.yatirim_erken_kapama(k, t);
    continue when (ek->>'tutar')::numeric < 1 or s.kasa - v_birak < (ek->>'tutar')::numeric;
    update oyun.sirketler set kasa = kasa - (ek->>'tutar')::numeric where id = s.id returning * into s;
    update oyun.yatirim_kredisi set kalan = 0, gecikmis = 0, durum = 'kapandi', kapanis = t where id = k.id;
    insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama, faaliyet_gelir, faaliyet_gider, dagitilan_kar) values (s.id, t, -(ek->>'tutar')::numeric, format('Yatırım kredisi #%s devlet satışı öncesi kapatıldı (%s)', k.id, k.amac), 0, 0, 0);
  end loop;
  v_fazla := floor(greatest(0, s.kasa - v_birak - oyun.yatirim_kredisi_borc(s.id)));
  if v_fazla >= 1000 then
    update oyun.sirketler set kasa = kasa - v_fazla where id = s.id returning * into s;
    insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama, faaliyet_gelir, faaliyet_gider, dagitilan_kar) values (s.id, t, -v_fazla, 'Sahipsiz şirket: kasa fazlası satış öncesi Hazine''ye alındı', 0, 0, 0);
    perform oyun.dvs_hazine(v_fazla, 'diger_gelir', format('Sahipsiz şirketin kasa fazlası: %s', s.ad));
    update oyun.dvs_takip set alinan = alinan + v_fazla where sirket_id = s.id;
  end if;
  v_deger := oyun.dvs_deger(s.id); v_ham := (oyun.sm_tasfiye_hesap(s.id)->>'ham')::numeric;
  v_taban := greatest(1000, ceil(greatest(v_deger * case when tk.tur = 1 then a.taban1 else a.taban2 end, v_ham) / 1000) * 1000);
  v_son := t + make_interval(hours => a.sure_saat);
  update oyun.sirket_teklif set durum = 'iptal' where sirket_id = s.id and durum = 'bekliyor';
  update oyun.ortak_sirket_devir set durum = 'iptal', kapanis = t where sirket_id = s.id and durum = 'bekliyor';
  update oyun.sirket_hisse_ilanlari set durum = 'iptal', kapanis = t where sirket_id = s.id and durum = 'acik';
  insert into oyun.dvs_lot(sirket_id, ad, tur, deger, taban, bas, ilk_bit, bit, sahipler, bilgi)
  values (s.id, s.ad, tk.tur, v_deger, v_taban, t, v_son, v_son, (select jsonb_agg(jsonb_build_object('user', o.user_id, 'pay', o.pay) order by o.pay desc) from oyun.sirket_ortaklari o where o.sirket_id = s.id),
    jsonb_build_object('sektor', s.sektor, 'kurulus', s.kurulus, 'sermaye', s.sermaye, 'kasa', floor(s.kasa), 'kar7', round(oyun.sirket_kar7(s.id)), 'borc', round(oyun.yatirim_kredisi_borc(s.id)), 'tasfiye', round(v_ham),
      'sube', (select count(*) from oyun.sirket_il_subeleri b where b.sirket_id = s.id), 'calisan', (select count(*) from oyun.istihdam i where i.sirket_id = s.id and i.durum = 'aktif'),
      'il', (select i.ad from oyun.iller i where i.id = coalesce((select m.il_id from oyun.sirket_merkezleri m where m.sirket_id = s.id), (select b.il_id from oyun.sirket_il_subeleri b where b.sirket_id = s.id order by b.id limit 1)))))
  returning id into v_id;
  return v_id;
end $f$;

-- Sahip geri döndüyse: teklif iade, alınan kasa şirkete
create or replace function oyun.dvs_sahip_dondu(p_sirket bigint) returns void language plpgsql security definer set search_path = '' as $f$
declare l oyun.dvs_lot; tk oyun.dvs_takip; t timestamptz := oyun.simdi();
begin
  select * into l from oyun.dvs_lot where sirket_id = p_sirket and durum = 'acik' for update;
  if l.id is not null then
    if l.lider is not null then
      perform oyun.para_islem(l.lider, l.en_yuksek, 'iade', format('Devlet satışı: %s satıştan çekildi, teklifin iade edildi', l.ad), t);
      update oyun.dvs_teklif set durum = 'iade' where lot_id = l.id and durum = 'lider';
      perform oyun.bildir(l.lider, format('Devlet satışı: %s satıştan çekildi. Teklifin olan %s ₺ cüzdanına döndü.', l.ad, oyun.tl(l.en_yuksek)), t);
    end if;
    update oyun.dvs_lot set durum = 'iptal', kapanis = t, sonuc = jsonb_build_object('neden', 'sahip') where id = l.id;
  end if;
  select * into tk from oyun.dvs_takip where sirket_id = p_sirket for update;
  if tk.alinan > 0 then
    update oyun.sirketler set kasa = kasa + tk.alinan where id = p_sirket and aktif;
    if found then
      insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama, faaliyet_gelir, faaliyet_gider, dagitilan_kar) values (p_sirket, t, tk.alinan, 'Devlet satışı iptal: Hazine''ye alınan kasa fazlası geri verildi', 0, 0, 0);
      perform oyun.dvs_hazine(-tk.alinan, 'diger_gelir', 'Devlet satışı iptali: şirkete kasa iadesi');
    end if;
  end if;
  delete from oyun.dvs_takip where sirket_id = p_sirket;
end $f$;

-- Alıcı çıkmayan (ya da değeri kalmamış) şirketin kapatılması. Paraya çevirme oranları genel_kurul_kapat 'tasfiye' ile aynıdır; para ortaklara değil Hazine'ye gider.
create or replace function oyun.dvs_sirket_kapat(p_sirket bigint, p_neden text) returns void language plpgsql security definer set search_path = '' as $f$
declare s oyun.sirketler; tk oyun.dvs_takip; h jsonb; x record; t timestamptz := oyun.simdi(); v_m numeric := oyun.pazar_tl_milyar(); v_sahip jsonb; v_havuz numeric; v_banka numeric;
begin
  perform pg_advisory_xact_lock(98763, hashtext(p_sirket::text));
  select * into s from oyun.sirketler where id = p_sirket for update; select * into tk from oyun.dvs_takip where sirket_id = p_sirket for update;
  if not s.aktif or not oyun.dvs_sahipsiz(s.id) or exists (select 1 from oyun.dvs_lot l where l.sirket_id = s.id and l.durum = 'acik') then return; end if;
  h := oyun.sm_tasfiye_hesap(s.id); v_havuz := floor((h->>'havuz')::numeric);
  v_sahip := (select jsonb_agg(jsonb_build_object('user', o.user_id, 'pay', o.pay)) from oyun.sirket_ortaklari o where o.sirket_id = s.id);
  update oyun.eko_urun_stok set adet = 0, guncelleme = t where sirket_id = s.id and adet > 0;
  update oyun.npc_stok set adet = 0 where sirket_id = s.id and adet > 0;
  for x in select a.* from oyun.eko_arsalar a where a.sahibi_sirket = s.id and a.durum = 'satildi' and not exists (select 1 from oyun.eko_yapilar y where y.arsa_id = a.id) loop
    update oyun.il_durum set kasa = kasa - least(greatest(kasa, 0), floor(0.9 * x.fiyat) / v_m) where il_id = x.il_id;
    update oyun.eko_arsalar set sahibi_sirket = null where id = x.id;
  end loop;
  update oyun.eko_projeler set kalan = 0 where sirket_id = s.id and kalan > 0;
  for x in select i.id from oyun.istihdam i where i.sirket_id = s.id and i.durum = 'aktif' loop perform oyun.ist_bitir(x.id, 'sona_erdi', 'sahipsiz kalan şirket kapatıldı', t); end loop;
  v_banka := oyun.dvs_banka_ode(v_sahip, v_havuz + coalesce(tk.alinan, 0), s.ad, t);
  update oyun.sirketler set aktif = false, kasa = 0, satilik = null, son_islem = t where id = s.id;
  perform oyun.dvs_hazine(v_havuz - v_banka, 'diger_gelir', format('Sahipsiz şirketin kapatılması: %s', s.ad));
  insert into oyun.dvs_kapanan(sirket_id, ad, tutar, bankaya, neden, zaman) values (s.id, s.ad, v_havuz, v_banka, p_neden, t) on conflict (sirket_id) do nothing;
  delete from oyun.dvs_takip where sirket_id = s.id;
  perform oyun.olay('ekonomi', format('Sahipsiz kalan %s kapatıldı.%s', s.ad, case when v_havuz - v_banka > 0 then format(' %s ₺ Hazine''ye geçti.', oyun.tl(v_havuz - v_banka)) else '' end), null::smallint, null::bigint, t);
end $f$;

create or replace function oyun.dvs_lot_kapat(p_lot bigint) returns text language plpgsql security definer set search_path = '' as $f$
declare l oyun.dvs_lot; s oyun.sirketler; tk oyun.dvs_takip; h jsonb; t timestamptz := oyun.simdi(); v_banka numeric; v_neden text; r record;
begin
  select * into l from oyun.dvs_lot where id = p_lot for update;
  if l.id is null or l.durum <> 'acik' or l.bit > t then return null; end if;
  if not oyun.dvs_sahipsiz(l.sirket_id) then perform oyun.dvs_sahip_dondu(l.sirket_id); return 'iptal'; end if;
  perform pg_advisory_xact_lock(98763, hashtext(l.sirket_id::text));
  select * into s from oyun.sirketler where id = l.sirket_id for update; select * into tk from oyun.dvs_takip where sirket_id = s.id for update;
  if l.lider is not null then
    h := oyun.sirket_hakki(l.lider);
    v_neden := case when not oyun.aktif_oyuncu_mu(l.lider) then 'hesabın şu an işlem yapamıyor'
                    when (h->>'kullanilan')::int >= (h->>'hak')::int and not exists (select 1 from oyun.profiller where id = l.lider and coalesce(yonetici, false)) then 'şirket hakkın bu arada doldu' end;
    if v_neden is not null then -- aynı turla yarın yeniden satışa çıkar
      perform oyun.para_islem(l.lider, l.en_yuksek, 'iade', format('Devlet satışı: %s devredilemedi, teklifin iade edildi', l.ad), t);
      update oyun.dvs_teklif set durum = 'iade' where lot_id = l.id and durum = 'lider';
      update oyun.dvs_lot set durum = 'iptal', kapanis = t, sonuc = jsonb_build_object('neden', 'alici') where id = l.id;
      perform oyun.bildir(l.lider, format('Devlet satışı: %s sana devredilemedi, çünkü %s. %s ₺ cüzdanına döndü.', l.ad, v_neden, oyun.tl(l.en_yuksek)), t);
      return 'iptal';
    end if;
    for r in select o.user_id, o.pay from oyun.sirket_ortaklari o where o.sirket_id = s.id loop
      insert into oyun.ban_pay_devir(sirket_id, banli, alici, pay, tur, zaman) values (s.id, r.user_id, l.lider, r.pay, 'devlet_satisi', t);
    end loop;
    update oyun.eko_ortak_gunluk_hak set hak = cekilen where sirket_id = s.id and hak > cekilen; -- eski sahibin çekilmemiş kâr payı şirkette kalır
    delete from oyun.sirket_ortaklari where sirket_id = s.id;
    insert into oyun.sirket_ortaklari(sirket_id, user_id, pay) values (s.id, l.lider, 100);
    perform set_config('oyun.ilan_senkron', '1', true);
    update oyun.sirketler set yonetici = l.lider, satilik = null where id = s.id; -- ticaret_devir_kayit'e yazılmaz: tetiği devir vergisini satıcının cüzdanından keser, burada satıcı devlettir
    perform set_config('oyun.ilan_senkron', '', true);
    v_banka := oyun.dvs_banka_ode(l.sahipler, l.en_yuksek + tk.alinan, s.ad, t);
    perform oyun.dvs_hazine(l.en_yuksek - v_banka, 'ozellestirme', format('Devlet satışı: %s', s.ad));
    update oyun.dvs_teklif set durum = 'kazandi' where lot_id = l.id and durum = 'lider';
    update oyun.dvs_lot set durum = 'satildi', kapanis = t, sonuc = jsonb_build_object('hazine', l.en_yuksek - v_banka, 'banka', v_banka, 'alinan', tk.alinan) where id = l.id;
    delete from oyun.dvs_takip where sirket_id = s.id;
    perform oyun.bildir(l.lider, format('Devlet satışı: %s artık senin! %s ₺ ile açık artırmayı kazandın. Şirketlerim ekranından yönetmeye başlayabilirsin.', s.ad, oyun.tl(l.en_yuksek)), t);
    perform oyun.olay('ekonomi', format('Devlet, sahipsiz kalan %s şirketini %s ₺ bedelle %s adlı oyuncuya sattı.', s.ad, oyun.tl(l.en_yuksek), oyun.m2_ad(l.lider)), null::smallint, null::bigint, t);
    return 'satildi';
  end if;
  update oyun.dvs_lot set durum = 'satilmadi', kapanis = t where id = l.id;
  if l.tur = 1 then update oyun.dvs_takip set tur = 2 where sirket_id = s.id;
  else perform oyun.dvs_sirket_kapat(s.id, 'İki açık artırmada da alıcı çıkmadı'); end if;
  return 'satilmadi';
end $f$;

-- Dakikalık iş: süresi dolanı sonuçlandır, dönen sahibi ayır, 20.00'de günün satışını aç
create or replace function oyun.dvs_tick() returns jsonb language plpgsql security definer set search_path = '' as $f$
declare a oyun.dvs_ayar; t timestamptz := oyun.simdi(); y timestamp := t at time zone 'Europe/Istanbul'; r record; v_acilan text[] := '{}'; v_kapanan int := 0; v_id bigint; v_kota int;
begin
  if not pg_try_advisory_xact_lock(20261231, 77) then return null; end if;
  select * into a from oyun.dvs_ayar;
  for r in select id from oyun.dvs_lot where durum = 'acik' and bit <= t order by bit limit 20 loop
    begin perform oyun.dvs_lot_kapat(r.id); v_kapanan := v_kapanan + 1; exception when others then raise warning 'dvs lot %: %', r.id, sqlerrm; end;
  end loop;
  if extract(minute from y)::int % 10 <> 0 then return jsonb_build_object('kapanan', v_kapanan); end if;
  for r in select k.sirket_id, s.aktif from oyun.dvs_takip k join oyun.sirketler s on s.id = k.sirket_id where not oyun.dvs_sahipsiz(k.sirket_id) limit 50 loop
    begin perform oyun.dvs_sahip_dondu(r.sirket_id); exception when others then raise warning 'dvs dönüş %: %', r.sirket_id, sqlerrm; end;
  end loop;
  insert into oyun.dvs_takip(sirket_id, ilk)
    select s.id, coalesce((select max(k.baslangic) from oyun.sirket_ortaklari o join oyun.mod_kisit k on k.hedef = o.user_id and k.kod = 'engel' and k.kalkis is null and k.bitis is null where o.sirket_id = s.id having count(*) >= (select count(*) from oyun.sirket_ortaklari o where o.sirket_id = s.id)), t)
      from oyun.sirketler s where s.aktif and not exists (select 1 from oyun.dvs_takip k where k.sirket_id = s.id)
       and not exists (select 1 from oyun.sirket_ortaklari o join oyun.profiller p on p.id = o.user_id where o.sirket_id = s.id and not coalesce(p.yasakli, false)) and oyun.dvs_sahipsiz(s.id)
    on conflict do nothing;
  if not oyun.uzaktan_modul_acik('devlet_satisi') or extract(hour from y)::int < a.saat then return jsonb_build_object('kapanan', v_kapanan); end if;
  v_kota := a.gunluk - (select count(*) from oyun.dvs_lot l where (l.bas at time zone 'Europe/Istanbul')::date = y::date);
  for r in select k.sirket_id, s.ad from oyun.dvs_takip k join oyun.sirketler s on s.id = k.sirket_id
            where not k.bekle and k.ilk <= t - make_interval(hours => a.bekleme_saat) and not exists (select 1 from oyun.dvs_lot l where l.sirket_id = k.sirket_id and (l.durum = 'acik' or (l.bas at time zone 'Europe/Istanbul')::date = y::date))
            order by k.tur, k.ilk, k.sirket_id limit 30 loop
    exit when v_kota <= 0;
    begin
      if (oyun.sm_tasfiye_hesap(r.sirket_id)->>'ham')::numeric <= 0 then perform oyun.dvs_sirket_kapat(r.sirket_id, 'Kasası ve satılacak varlığı yok');
      else v_id := oyun.dvs_lot_ac(r.sirket_id); if v_id is not null then v_acilan := v_acilan || r.ad; v_kota := v_kota - 1; end if; end if;
    exception when others then raise warning 'dvs açılış %: %', r.sirket_id, sqlerrm; end;
  end loop;
  if cardinality(v_acilan) > 0 then
    perform oyun.olay('ekonomi', format('Devlet, sahipsiz kalan %s şirketi açık artırmaya çıkardı: %s. Teklifler 24 saat sürüyor (Ekonomi › Devlet Satışı).', cardinality(v_acilan), array_to_string(v_acilan, ', ')), null::smallint, null::bigint, t);
  end if;
  return jsonb_build_object('kapanan', v_kapanan, 'acilan', to_jsonb(v_acilan));
end $f$;

create or replace function oyun.dvs_json(l oyun.dvs_lot, u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select l.bilgi || jsonb_build_object('id', l.id, 'ad', l.ad, 'tur', l.tur, 'deger', l.deger, 'taban', l.taban, 'bit', l.bit, 'durum', l.durum, 'en_yuksek', l.en_yuksek, 'teklif_sayisi', l.teklif_sayisi, 'lider', case when l.lider is not null then oyun.m2_ad(l.lider) end,
    'lider_benim', coalesce(l.lider = u, false), 'en_az', oyun.dvs_en_az(l), 'teklifim', (select max(x.tutar) from oyun.dvs_teklif x where x.lot_id = l.id and x.kim = u), 'kapanis', l.kapanis)
$f$;

create or replace function public.devlet_satis_ekrani() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); a oyun.dvs_ayar; t timestamptz := oyun.simdi();
begin
  select * into a from oyun.dvs_ayar;
  return jsonb_build_object('simdi', t, 'acik', oyun.uzaktan_modul_acik('devlet_satisi'), 'saat', a.saat, 'gunluk', a.gunluk, 'taban1', a.taban1, 'taban2', a.taban2, 'kisi_gun', a.kisi_gun, 'bekleme_gun', a.bekleme_saat / 24,
    'lotlar', coalesce((select jsonb_agg(oyun.dvs_json(l, p.id) order by l.bit, l.id) from oyun.dvs_lot l where l.durum = 'acik'), '[]'::jsonb),
    'sirada', (select count(*) from oyun.dvs_takip k where not k.bekle and not exists (select 1 from oyun.dvs_lot l where l.sirket_id = k.sirket_id and l.durum = 'acik')),
    'sonuclar', coalesce((select jsonb_agg(jsonb_build_object('ad', x.ad, 'durum', x.durum, 'bedel', x.en_yuksek, 'alici', case when x.lider is not null then oyun.m2_ad(x.lider) end, 'zaman', x.kapanis) order by x.kapanis desc) from (select * from oyun.dvs_lot l where l.durum in ('satildi', 'satilmadi') order by l.kapanis desc limit 15) x), '[]'::jsonb),
    'cuzdan', (select c.para from oyun.cuzdan c where c.user_id = p.id), 'hak', oyun.sirket_hakki(p.id));
end $f$;

create or replace function public.devlet_satis_lot(p_lot bigint) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); l oyun.dvs_lot;
begin
  select * into l from oyun.dvs_lot where id = p_lot;
  if l.id is null then raise exception 'Satış bulunamadı.'; end if;
  return oyun.dvs_json(l, p.id) || jsonb_build_object('simdi', oyun.simdi(), 'engel', case when l.durum = 'acik' then oyun.dvs_engel(l.id, p.id) end, 'cuzdan', (select c.para from oyun.cuzdan c where c.user_id = p.id),
    'teklifler', coalesce((select jsonb_agg(jsonb_build_object('kim', oyun.m2_ad(x.kim), 'benim', x.kim = p.id, 'tutar', x.tutar, 'zaman', x.zaman, 'durum', x.durum) order by x.id desc) from (select * from oyun.dvs_teklif q where q.lot_id = l.id order by q.id desc limit 20) x), '[]'::jsonb));
end $f$;

create or replace function public.devlet_satis_teklif(p_lot bigint, p_tutar numeric) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); l oyun.dvs_lot; t timestamptz := oyun.simdi(); v numeric := round(p_tutar); v_e text;
begin
  if not oyun.uzaktan_modul_acik('devlet_satisi') then raise exception 'Devlet satışı şu an kapalı.'; end if;
  perform pg_advisory_xact_lock(20261231, hashtext(p.id::text)); -- aynı oyuncu iki şirkete aynı anda teklif veremesin
  select * into l from oyun.dvs_lot where id = p_lot for update;
  if l.id is null then raise exception 'Satış bulunamadı.'; end if;
  if l.durum <> 'acik' or l.bit <= t then raise exception 'Bu satış sona erdi.'; end if;
  v_e := oyun.dvs_engel(l.id, p.id); if v_e is not null then raise exception '%', v_e; end if;
  if v is null or not (v >= oyun.dvs_en_az(l)) then raise exception 'Teklif en az % ₺ olmalı.', oyun.tl(oyun.dvs_en_az(l)); end if;
  if v > 1000000000 then raise exception 'Teklif çok yüksek.'; end if;
  if l.lider = p.id then
    perform oyun.para_islem(p.id, -(v - l.en_yuksek), 'sirket', format('Devlet satışı: %s teklifini %s ₺''ye yükselttin (fark bloke)', l.ad, oyun.tl(v)), t);
  else
    perform oyun.para_islem(p.id, -v, 'sirket', format('Devlet satışı: %s için %s ₺ teklif (bloke)', l.ad, oyun.tl(v)), t);
    if l.lider is not null then
      perform oyun.para_islem(l.lider, l.en_yuksek, 'iade', format('Devlet satışı: %s teklifin geçildi, bloke tutar iade edildi', l.ad), t);
      perform oyun.bildir(l.lider, format('Devlet satışı: %s için teklifin geçildi. Yeni teklif %s ₺. %s ₺ cüzdanına döndü.', l.ad, oyun.tl(v), oyun.tl(l.en_yuksek)), t);
    end if;
  end if;
  update oyun.dvs_teklif set durum = 'gecildi' where lot_id = l.id and durum = 'lider';
  insert into oyun.dvs_teklif(lot_id, kim, tutar, zaman) values (l.id, p.id, v, t);
  update oyun.dvs_lot set en_yuksek = v, lider = p.id, teklif_sayisi = teklif_sayisi + 1, bit = case when bit - t < interval '5 minutes' then greatest(bit, least(ilk_bit + interval '2 hours', t + interval '5 minutes')) else bit end where id = l.id;
  return public.devlet_satis_lot(l.id);
end $f$;

do $g$ declare r text; f regprocedure; begin
  foreach r in array array['dvs_ayar','dvs_takip','dvs_lot','dvs_teklif','dvs_kapanan'] loop execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and p.proname like 'dvs\_%' loop execute format('revoke all on function %s from public, anon, authenticated', f); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('devlet_satis_ekrani','devlet_satis_lot','devlet_satis_teklif') loop execute format('revoke all on function %s from public, anon', f); execute format('grant execute on function %s to authenticated, service_role', f); end loop;
end $g$;
do $c$ begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    if exists (select 1 from cron.job where jobname = 'devlet-satisi') then perform cron.unschedule('devlet-satisi'); end if;
    perform cron.schedule('devlet-satisi', '* * * * *', 'select oyun.dvs_tick()');
  end if;
end $c$;
