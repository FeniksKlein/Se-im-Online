-- 01.01.2027 · OTO GALERİLER GERÇEK OYUNCUYA SATAR (Ercan: "npc ler araba almasın artık gerçek insanlar alsın ve kar marjı da npc alımlarındakine yakın olsun" · "bayilerin alışı sabit fiyat olsun, satış fiyatlarını kendileri belirlesinler" · "stok varsa satabilsin ya da otomatik satın alma talimatı girebilsin, x arabasından 2 tane kaldığında otomatik y kadar al")
-- KALICI KURALLAR
--  1) Dört model galerinin stok ürünüdür (npc_urun_katalog, sektor oto_galeri): oto_halk, oto_aile, oto (Kaçkar; eski "ikinci el araç" kodu), oto_luks. Alış alis_ref, tavsiye satis_ref: il ve endeksle DEĞİŞMEZ. Alış tavsiyenin %85'i; yapay müşteri dönemindeki araç başı net kâra (%12) denk gelir.
--  2) Galeri fiyatını tavsiyenin %90-115'i arasında koyar. Üst sınır para aktarmayı önler: araba en çok tavsiye fiyatın %85'inden geri alındığı için al-sat döngüsü her vergi oranında zarar eder (plk_ayar.sat_oran yükseltilirse yeniden hesapla).
--  3) Stoğu olmayan satamaz ve kiralayamaz. Otomatik sipariş: stok eşiğe inince kasadaki paranın yettiği kadar, en çok yazılan adet alınır.
--  4) Kira: 1, 3 ya da 7 gün; günlük ücret tavsiyenin %0,8-1,2'si. Vergi ve bakımı galeri öder. Süre bitince araba stoğa döner, plaka oyuncuda kalır.
--  5) Yapay müşteri araba almaz. Geri açmak: update oyun.uzaktan_modul_ayar set acik = true where kod = 'oto_npc'; Şube gelirleri (npc_sube_gunluk_net) ve günlük kâr dağıtımı eskisi gibi sürer.
-- araba_kapali'dan SONRA çalışır; iki kez çalıştırmak güvenlidir. Arabaları açmak: update oyun.uzaktan_modul_ayar set acik = true where kod = 'araba';
set local lock_timeout = '4s';
insert into oyun.uzaktan_modul_ayar(kod, ad, acik, aciklama) values ('oto_npc', 'Galeride yapay müşteri', false, 'Açılırsa yapay müşteriler oto galerilerden yeniden araba alır. Kapalıyken galeriler yalnız gerçek oyuncuya satar.') on conflict (kod) do nothing;
update oyun.npc_urun_katalog set ad = 'Kaçkar (adet)', alis_ref = 595000, satis_ref = 700000 where kod = 'oto' and sektor = 'oto_galeri';
insert into oyun.npc_urun_katalog(kod, sektor, ad, alis_ref, satis_ref, gunluk_talep) values ('oto_halk', 'oto_galeri', 'Kırlangıç (adet)', 102000, 120000, 2), ('oto_aile', 'oto_galeri', 'Poyraz (adet)', 238000, 280000, 2), ('oto_luks', 'oto_galeri', 'Payitaht (adet)', 1360000, 1600000, 2) on conflict (kod) do nothing;
alter table oyun.plk_model add column if not exists urun text;
update oyun.plk_model set urun = case kod when 'suv' then 'oto' else 'oto_' || kod end where urun is null;
alter table oyun.plk_ayar add column if not exists kira_alt numeric not null default .008;
alter table oyun.plk_ayar add column if not exists kira_ust numeric not null default .012;
alter table oyun.plk_ayar add column if not exists satis_alt numeric not null default .90;
alter table oyun.plk_ayar add column if not exists satis_ust numeric not null default 1.15;
update oyun.plk_ayar set sat_oran = .85 where sat_oran = .90;
alter table oyun.crs_arac add column if not exists kira_bitis timestamptz;
alter table oyun.crs_arac add column if not exists kira_maliyet numeric;
create index if not exists crs_arac_kira on oyun.crs_arac(kira_bitis) where kira_bitis is not null;
create table if not exists oyun.plk_bayi (sirket_id bigint not null references oyun.sirketler(id) on delete cascade, model text not null references oyun.plk_model(kod), kira numeric, kira_acik boolean not null default true, oto_acik boolean not null default false, oto_esik int not null default 0 check (oto_esik between 0 and 50), oto_adet int not null default 1 check (oto_adet between 1 and 50), uyari timestamptz, primary key (sirket_id, model));
create index if not exists plk_bayi_oto on oyun.plk_bayi(sirket_id) where oto_acik;
do $g$ begin if to_regclass('oyun.pazar_sektor') is not null then update oyun.pazar_sektor set aciklama = 'Arabaları sabit fiyattan alır, kendi fiyatıyla gerçek oyunculara satar ya da kiralar.' where kod = 'oto_galeri'; end if; end $g$;

-- Araba fiyatları il ve endeksle oynamaz
create or replace function oyun.npc_piyasa_fiyati(p_urun text, p_il smallint, p_tip text, p_gun date default null::date) returns numeric language sql stable set search_path to '' as $function$
 select case when x.sektor = 'oto_galeri' then case when p_tip = 'alis' then x.alis_ref else x.satis_ref end else round((case when p_tip = 'alis' then x.alis_ref * power(oyun.il_fiyat_duzeyi(p_il), 0.4)
                    else x.satis_ref * power(oyun.il_fiyat_duzeyi(p_il), 0.6) end)
   *(1+((hashtext(x.kod||':'||p_il::text||':'||coalesce(p_gun,(now() at time zone 'Europe/Istanbul')::date)::text)
   & 2147483647)%601 - 300)::numeric/10000)
   *coalesce((select endeks from oyun.ulke where id=1),1),2) end
 from oyun.npc_urun_katalog x where x.kod=p_urun
$function$;
select oyun_yonetim.yama('public.npc_isletme_islem(text,bigint,text,integer,numeric)', $a$then v_alt:=0.90; v_ust:=1.05;$a$, $b$then v_alt:=0.90; v_ust:=1.15;$b$);
do $g$ begin if to_regprocedure('oyun.npc_isletme_tick()') is not null then
  perform oyun_yonetim.yama('oyun.npc_isletme_tick()', $a$where ns.sirket_id=s.id and ns.adet>0 order by random()$a$, $b$where ns.sirket_id=s.id and ns.adet>0 and (s.sektor<>'oto_galeri' or oyun.uzaktan_modul_acik('oto_npc')) /*OTO_NPC_20270101*/ order by random()$b$);
end if; end $g$;
-- Eski uygulama Çarşı'da her galeride 'oto' bekler: yalnız Kaçkar'ı olan galeriler 'h' listesine girer, yeni ekran carsi_galeriler'i kullanır
select oyun_yonetim.yama('oyun.crs_ortak()', $a$join oyun.pazar_sirket ps on ps.sirket_id = s.id join oyun.iller i on i.id = ps.il_id where x.adet > 0 and x.satis_fiyati > 0 group by s.id, s.ad, s.sektor, i.ad$a$, $b$join oyun.pazar_sirket ps on ps.sirket_id = s.id join oyun.iller i on i.id = ps.il_id where x.adet > 0 and x.satis_fiyati > 0 and (s.sektor <> 'oto_galeri' or x.urun = 'oto') group by s.id, s.ad, s.sektor, i.ad$b$);

-- kira_bitis eklendi: dönüş tipi değiştiği için önce düşürülür (yalnız sunucu içi kullanım)
drop function if exists oyun.plk_araclar(uuid);
create function oyun.plk_araclar(u uuid) returns table(ref text, arac_id bigint, eser_id bigint, model text, renk smallint, tip smallint, fiyat numeric, zaman timestamptz, borc numeric, satilir boolean, no text, kira_bitis timestamptz) language sql stable set search_path = '' as $f$
  select 'a' || x.id, x.id, null::bigint, coalesce(x.model, 'suv'), x.renk, x.tip, x.fiyat, x.zaman, x.borc, x.model is not null and x.kira_bitis is null, null, x.kira_bitis from oyun.crs_arac x where x.user_id = u and (x.kira_bitis is null or x.kira_bitis > oyun.simdi())
  union all
  select 'e' || e.id, null, e.id, 'klasik', case e.katalog when 'o_b62_kiraz' then 0 when 'o_b62_krem' then 1 else 2 end::smallint, 0::smallint, coalesce(e.alis_bedeli, 0), coalesce(e.alis_zaman, e.olusturma), 0, false, e.no::text, null from oyun.muzayede_eserler e where e.sahip = u and e.katalog in ('o_b62_kiraz', 'o_b62_krem', 'o_b62_cam') and e.durum in ('kasa', 'sergide', 'artirmada') $f$;

-- Geri alış: ödenen ile tavsiyenin küçüğü x sat_oran, eksi noter
create or replace function oyun.plk_geri(p_model text, p_fiyat numeric) returns numeric language sql stable set search_path = '' as $f$ select floor(least(p_fiyat, m.fiyat) * a.sat_oran) from oyun.plk_model m, oyun.plk_ayar a where m.kod = p_model and a.id $f$;
create or replace function oyun.plk_kira(p_sirket bigint, p_model text) returns numeric language sql stable set search_path = '' as $f$ select coalesce((select b.kira from oyun.plk_bayi b where b.sirket_id = p_sirket and b.model = p_model), round(m.fiyat * .01)) from oyun.plk_model m where m.kod = p_model $f$;
create or replace function oyun.plk_kira_acik(p_sirket bigint, p_model text) returns boolean language sql stable set search_path = '' as $f$ select coalesce((select b.kira_acik from oyun.plk_bayi b where b.sirket_id = p_sirket and b.model = p_model), true) $f$;

-- Otomatik sipariş: şirket kilidi çağıranda. Alınan adedi döndürür
create or replace function oyun.plk_oto_siparis(p_sirket bigint, p_model text, t timestamptz) returns int language plpgsql set search_path = '' as $f$
declare b oyun.plk_bayi; u oyun.npc_urun_katalog; s oyun.sirketler; v int; n int; h uuid;
begin
  select * into b from oyun.plk_bayi where sirket_id = p_sirket and model = p_model and oto_acik; if b.sirket_id is null then return 0; end if;
  select k.* into u from oyun.npc_urun_katalog k join oyun.plk_model m on m.urun = k.kod where m.kod = p_model;
  select * into s from oyun.sirketler where id = p_sirket and aktif and sektor = 'oto_galeri'; if s.id is null then return 0; end if;
  select coalesce((select adet from oyun.npc_stok where sirket_id = p_sirket and urun = u.kod), 0) into v; if v > b.oto_esik then return 0; end if;
  n := least(b.oto_adet, floor(s.kasa / u.alis_ref)::int); h := oyun.sirket_karar_sahibi(p_sirket);
  if n < 1 then
    if h is not null and (b.uyari is null or b.uyari < t - interval '24 hours') then update oyun.plk_bayi set uyari = t where sirket_id = p_sirket and model = p_model;
      perform oyun.bildir(h, format('%s: otomatik %s siparişi verilemedi. Kasada bir araba için %s ₺ yok.', s.ad, split_part(u.ad, ' (', 1), oyun.tl(u.alis_ref)), t); end if;
    return 0;
  end if;
  update oyun.sirketler set kasa = kasa - n * u.alis_ref, son_islem = t where id = p_sirket;
  insert into oyun.npc_stok(sirket_id, urun, adet, alis_ortalama, satis_fiyati) values (p_sirket, u.kod, n, u.alis_ref, u.satis_ref)
    on conflict (sirket_id, urun) do update set alis_ortalama = round((oyun.npc_stok.adet * oyun.npc_stok.alis_ortalama + excluded.adet * excluded.alis_ortalama) / (oyun.npc_stok.adet + excluded.adet), 2), adet = oyun.npc_stok.adet + excluded.adet, satis_fiyati = case when oyun.npc_stok.satis_fiyati > 0 then oyun.npc_stok.satis_fiyati else excluded.satis_fiyati end, son_guncelleme = now();
  insert into oyun.npc_satis_kayit(sirket_id, urun, adet, tutar, maliyet, tur, zaman) values (p_sirket, u.kod, n, n * u.alis_ref, n * u.alis_ref, 'alim', t);
  return n;
end $f$;
-- Galeri gelirinin vergisi ve kaydı: yapay müşteri satışıyla aynı hesap (KDV kârdan, binde 6 işlem gideri, kurumlar vergisi). p_gider: kiradaki vergi ve bakım
create or replace function oyun.plk_gelir(s oyun.sirketler, p_urun text, p_tutar numeric, p_maliyet numeric, p_gider numeric, p_aciklama text, t timestamptz) returns numeric language plpgsql set search_path = '' as $f$
declare o numeric := oyun.eko_vergi_oran('kdv'); kv numeric := oyun.eko_vergi_oran('kurumlar'); kar numeric := greatest(0, p_tutar - p_maliyet); kdv numeric; dg numeric; kur numeric; net numeric; v bigint;
begin
  kdv := round(kar * o / (100 + o), 2); dg := round(p_tutar * .006, 2) + p_gider; kur := round(greatest(0, kar - kdv - dg) * kv / 100, 2); net := p_tutar - p_maliyet - kdv - dg - kur;
  update oyun.sirketler set kasa = kasa + p_tutar - kdv - dg - kur, son_islem = t where id = s.id;
  insert into oyun.npc_satis_kayit(sirket_id, urun, adet, tutar, maliyet, vergi, isletme_gideri, tur, zaman) values (s.id, p_urun, 1, p_tutar, p_maliyet, kdv + kur, dg, 'npc_satis', t) returning id into v;
  insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama, faaliyet_gelir, faaliyet_gider, dagitilan_kar) values (s.id, t, net, format('%s · kasaya giren %s ₺', p_aciklama, oyun.tl(p_tutar - kdv - dg - kur)), p_tutar, p_maliyet + kdv + dg + kur, 0);
  if kdv + kur + p_gider > 0 then perform oyun.hazine_kaydet('dolayli_vergi', (kdv + kur + p_gider) / oyun.pazar_tl_milyar(), 'Oto galeriler'); end if;
  if kdv > 0 then insert into oyun.eko_vergi_hareket(sirket_id, kod, matrah, oran, tutar, kaynak, kaynak_id, zaman) values (s.id, 'kdv', p_tutar, o, kdv, 'npc_satis', v, t); end if;
  if kur > 0 then insert into oyun.eko_vergi_hareket(sirket_id, kod, matrah, oran, tutar, kaynak, kaynak_id, zaman) values (s.id, 'kurumlar', greatest(0, kar - kdv - dg), kv, kur, 'npc_satis', v, t); end if;
  return net;
end $f$;

-- ------------------------------------------------------------------ alıcı
create or replace function public.carsi_galeriler() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu();
begin
  return coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'ad', q.ad, 'il', q.il, 'kisi', oyun.crs_kisi(oyun.sirket_karar_sahibi(q.id)), 'yasak', oyun.crs_yasak(q.id, p.id), 'u', q.u) order by q.id) from (
    select s.id, s.ad, i.ad il, jsonb_object_agg(m.kod, jsonb_build_array(x.satis_fiyati, x.adet, case when oyun.plk_kira_acik(s.id, m.kod) then oyun.plk_kira(s.id, m.kod) end)) u from oyun.npc_stok x join oyun.plk_model m on m.urun = x.urun and m.satilik join oyun.sirketler s on s.id = x.sirket_id and s.aktif and s.sektor = 'oto_galeri'
      join oyun.pazar_sirket ps on ps.sirket_id = s.id join oyun.iller i on i.id = ps.il_id where x.adet > 0 and x.satis_fiyati > 0 group by s.id, s.ad, i.ad) q), '[]');
end $f$;
-- Satış ve kiranın ortak bölümü. p_gun 0: satış
create or replace function oyun.plk_galeri_al(p oyun.profiller, p_model text, p_renk int, p_gun int, p_fiyat numeric, p_galeri bigint) returns jsonb language plpgsql set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); a oyun.plk_ayar; m oyun.plk_model; s oyun.sirketler; x oyun.npc_stok; n int; en int; f numeric; tut numeric; net numeric; v bigint; h uuid; sip int;
begin
  if not oyun.uzaktan_modul_acik('araba') then raise exception 'Araba satışı şu an kapalı.'; end if;
  select * into a from oyun.plk_ayar where id; select * into m from oyun.plk_model where kod = p_model and satilik; if m.kod is null then raise exception 'Bu araba satılmıyor.'; end if;
  if p_renk is null or p_renk not between 0 and 2 then raise exception 'Bir renk seç.'; end if;
  if p_galeri is null then raise exception 'Bir galeri seç. Galerileri görmüyorsan oyunu kapatıp yeniden aç.'; end if;
  if oyun.crs_yasak(p_galeri, p.id) then raise exception 'Bu galeriden araba alamazsın. Başka bir galeri seç.'; end if;
  perform pg_advisory_xact_lock(hashtext('crs_arac'), hashtext(p.id::text)); select arac_en_cok into en from oyun.crs_ayar where id;
  select count(*) into n from oyun.crs_arac where user_id = p.id and (kira_bitis is null or kira_bitis > t); if n >= en then raise exception 'Garajında en çok % araç durabilir. Önce birini sat.', en; end if;
  perform pg_advisory_xact_lock(98763, hashtext(p_galeri::text)); select * into s from oyun.sirketler where id = p_galeri and aktif and sektor = 'oto_galeri' for update; if s.id is null then raise exception 'Bu galeri kapanmış. Başka bir galeri seç.'; end if;
  select * into x from oyun.npc_stok where sirket_id = s.id and urun = m.urun for update; if x.sirket_id is null or x.adet < 1 or x.satis_fiyati <= 0 then raise exception 'Bu galeride % kalmadı. Başka bir galeri seç.', m.ad; end if;
  if p_gun = 0 then f := x.satis_fiyati; tut := f; else if not oyun.plk_kira_acik(s.id, m.kod) then raise exception 'Bu galeri % kiralamıyor.', m.ad; end if; f := oyun.plk_kira(s.id, m.kod); tut := f * p_gun; end if;
  if p_fiyat is distinct from f then raise exception 'Fiyat değişti: % ₺. Yeniden bak.', oyun.tl(f); end if;
  perform oyun.para_islem(p.id, -tut, 'arac', case p_gun when 0 then format('Araba alımı: %s (%s)', m.ad, s.ad) else format('Araba kirası: %s, %s gün (%s)', m.ad, p_gun, s.ad) end, t);
  update oyun.npc_stok set adet = adet - 1, son_guncelleme = t where sirket_id = s.id and urun = m.urun;
  net := oyun.plk_gelir(s, m.urun, tut, case p_gun when 0 then x.alis_ortalama else 0 end, case p_gun when 0 then 0 else round(m.fiyat * a.gider_oran * p_gun / 7) end, format('%s: %s, %s', case p_gun when 0 then 'Araba satışı' else p_gun || ' günlük kira' end, m.ad, oyun.crs_kisi(p.id) ->> 'ad'), t);
  insert into oyun.crs_arac(user_id, sirket_id, tip, fiyat, zaman, model, renk, vergi_son, kira_bitis, kira_maliyet) values (p.id, s.id, m.tip, tut, t, m.kod, p_renk, t, case when p_gun > 0 then t + make_interval(days => p_gun) end, case when p_gun > 0 then x.alis_ortalama end) returning id into v;
  sip := oyun.plk_oto_siparis(s.id, m.kod, t); h := oyun.sirket_karar_sahibi(s.id);
  if h is not null then perform oyun.bildir(h, format('%s, %s galerinden %s %s. Galeriye net %s ₺ kaldı, stokta %s %s var%s.', oyun.crs_kisi(p.id) ->> 'ad', s.ad, m.ad, case p_gun when 0 then 'aldı' else format('kiraladı (%s gün)', p_gun) end, oyun.tl(net), x.adet - 1 + sip, m.ad, case when sip > 0 then format(' (%s yeni sipariş verildi)', sip) else '' end), t); end if;
  delete from oyun.genel_onbellek where anahtar = 'crs_vitrin';
  return jsonb_build_object('id', v, 'plakali', oyun.plk_oto(p.id, null, v) is not null, 'bitis', case when p_gun > 0 then t + make_interval(days => p_gun) end);
end $f$;
create or replace function public.carsi_arac_yeni(p_model text, p_renk int, p_fiyat numeric, p_galeri bigint default null) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); begin return oyun.plk_galeri_al(p, p_model, p_renk, 0, p_fiyat, p_galeri); end $f$;
create or replace function public.carsi_arac_kirala(p_model text, p_renk int, p_gun int, p_fiyat numeric, p_galeri bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); begin if p_gun is null or p_gun not in (1, 3, 7) then raise exception 'Kira 1, 3 ya da 7 gün olur.'; end if; return oyun.plk_galeri_al(p, p_model, p_renk, p_gun, p_fiyat, p_galeri); end $f$;
create or replace function public.carsi_arac_al(p_galeri bigint, p_tip integer, p_fiyat numeric) returns jsonb language plpgsql security definer set search_path to '' as $f$ begin raise exception 'Araba satışı yenilendi. Oyunu kapatıp yeniden aç.'; end $f$;
create or replace function public.carsi_arac_sat(p_id bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); t timestamptz := oyun.simdi(); a oyun.plk_ayar; x oyun.crs_arac; b numeric; nt numeric; od numeric;
begin
  select * into a from oyun.plk_ayar where id; perform pg_advisory_xact_lock(hashtext('crs_arac'), hashtext(p.id::text));
  select * into x from oyun.crs_arac where id = p_id and user_id = p.id for update; if x.id is null then raise exception 'Bu araba garajında değil.'; end if; if x.kira_bitis is not null then raise exception 'Kiralık araba satılamaz.'; end if; if x.model is null then raise exception 'Bu araba geri satılamaz.'; end if;
  b := oyun.plk_geri(x.model, x.fiyat); nt := round(b * a.noter_oran); od := greatest(0, b - nt - x.borc);
  delete from oyun.crs_arac where id = x.id; if od > 0 then perform oyun.para_islem(p.id, od, 'arac', format('İkinci el araç satışı: %s', (select ad from oyun.plk_model where kod = x.model)), t); end if;
  perform oyun.hazine_kaydet('dolayli_vergi', (nt + least(x.borc, b - nt)) / oyun.pazar_tl_milyar(), 'Araç noter harcı');
  return jsonb_build_object('tutar', od);
end $f$;
select oyun_yonetim.yama('public.carsi_garajim()', $a$'satis', case when g.satilir then floor(g.fiyat * a.sat_oran) - round(floor(g.fiyat * a.sat_oran) * a.noter_oran) end,$a$, $b$'kira', g.kira_bitis, 'satis', case when g.satilir then oyun.plk_geri(g.model, g.fiyat) - round(oyun.plk_geri(g.model, g.fiyat) * a.noter_oran) end,$b$);
select oyun_yonetim.yama('public.carsi_garajim()', $a$'gelen', coalesce($a$, $b$'bayi', coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'ad', s.ad) order by s.id) from oyun.sirket_ortaklari o join oyun.sirketler s on s.id = o.sirket_id and s.aktif and s.sektor = 'oto_galeri' where o.user_id = p.id and oyun.sirket_yonetici_mi(s.id, p.id)), '[]'), 'gelen', coalesce($b$);
select oyun_yonetim.yama('oyun.plk_gider_tick()', $a$where x.model is not null and coalesce($a$, $b$where x.model is not null and x.kira_bitis is null and coalesce($b$);

-- ------------------------------------------------------------------ galeri sahibi
create or replace function public.carsi_bayi(p_sirket bigint) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); s oyun.sirketler; a oyun.plk_ayar;
begin
  select * into s from oyun.sirketler where id = p_sirket and aktif and sektor = 'oto_galeri'; if s.id is null then raise exception 'Galeri bulunamadı.'; end if; if not oyun.sirket_yonetici_mi(s.id, p.id) then raise exception 'Bu galeriyi yönetme yetkin yok.'; end if; select * into a from oyun.plk_ayar where id;
  return jsonb_build_object('id', s.id, 'ad', s.ad, 'il', (select i.ad from oyun.pazar_sirket ps join oyun.iller i on i.id = ps.il_id where ps.sirket_id = s.id), 'kasa', floor(s.kasa), 'satis_alt', a.satis_alt, 'satis_ust', a.satis_ust, 'kira_alt', a.kira_alt, 'kira_ust', a.kira_ust, 'kdv', oyun.eko_vergi_oran('kdv'), 'kurumlar', oyun.eko_vergi_oran('kurumlar'), 'gider', a.gider_oran,
    'hafta', (select jsonb_build_object('satis', count(*) filter (where k.maliyet > 0), 'kira', count(*) filter (where k.maliyet = 0), 'net', round(coalesce(sum(k.tutar - k.maliyet - k.vergi - k.isletme_gideri), 0))) from oyun.npc_satis_kayit k where k.sirket_id = s.id and k.tur = 'npc_satis' and k.zaman > oyun.simdi() - interval '7 days'),
    'modeller', (select jsonb_agg(jsonb_build_object('kod', m.kod, 'urun', m.urun, 'ad', m.ad, 'tavsiye', m.fiyat, 'alis', u.alis_ref, 'stok', coalesce(x.adet, 0), 'maliyet', round(coalesce(x.alis_ortalama, 0)), 'fiyat', coalesce(nullif(x.satis_fiyati, 0), m.fiyat), 'kira', oyun.plk_kira(s.id, m.kod), 'kira_acik', oyun.plk_kira_acik(s.id, m.kod), 'kirada', (select count(*) from oyun.crs_arac c where c.sirket_id = s.id and c.model = m.kod and c.kira_bitis > oyun.simdi()),
        'oto', coalesce(b.oto_acik, false), 'esik', coalesce(b.oto_esik, 1), 'adet', coalesce(b.oto_adet, 2), 'en_ucuz', (select min(z.satis_fiyati) from oyun.npc_stok z join oyun.sirketler sz on sz.id = z.sirket_id and sz.aktif where z.urun = m.urun and z.adet > 0 and z.sirket_id <> s.id)) order by m.sira)
      from oyun.plk_model m join oyun.npc_urun_katalog u on u.kod = m.urun left join oyun.npc_stok x on x.sirket_id = s.id and x.urun = m.urun left join oyun.plk_bayi b on b.sirket_id = s.id and b.model = m.kod where m.satilik));
end $f$;
-- Kira ücreti ve otomatik sipariş talimatı. Talimat açılınca stok eşikteyse sipariş hemen verilir
create or replace function public.carsi_bayi_ayar(p_sirket bigint, p_model text, p_kira numeric, p_kira_acik boolean, p_oto boolean, p_esik int, p_adet int) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); s oyun.sirketler; a oyun.plk_ayar; m oyun.plk_model; n int := 0;
begin
  perform pg_advisory_xact_lock(98763, hashtext(p_sirket::text)); select * into s from oyun.sirketler where id = p_sirket and aktif and sektor = 'oto_galeri' for update; if s.id is null then raise exception 'Galeri bulunamadı.'; end if; if not oyun.sirket_yonetici_mi(s.id, p.id) then raise exception 'Bu galeriyi yönetme yetkin yok.'; end if;
  select * into a from oyun.plk_ayar where id; select * into m from oyun.plk_model where kod = p_model and satilik; if m.kod is null then raise exception 'Bu araba satılmıyor.'; end if;
  if p_kira is null or p_kira <> round(p_kira) or p_kira < ceil(m.fiyat * a.kira_alt) or p_kira > floor(m.fiyat * a.kira_ust) then raise exception 'Günlük kira % ₺ ile % ₺ arasında olmalı.', oyun.tl(ceil(m.fiyat * a.kira_alt)), oyun.tl(floor(m.fiyat * a.kira_ust)); end if;
  if p_esik is null or p_esik not between 0 and 50 then raise exception 'Kaç araba kalınca sipariş verileceğini 0 ile 50 arasında yaz.'; end if; if p_adet is null or p_adet not between 1 and 50 then raise exception 'Sipariş adedi 1 ile 50 arasında olmalı.'; end if;
  insert into oyun.plk_bayi(sirket_id, model, kira, kira_acik, oto_acik, oto_esik, oto_adet) values (s.id, m.kod, p_kira, coalesce(p_kira_acik, true), coalesce(p_oto, false), p_esik, p_adet)
    on conflict (sirket_id, model) do update set kira = excluded.kira, kira_acik = excluded.kira_acik, oto_acik = excluded.oto_acik, oto_esik = excluded.oto_esik, oto_adet = excluded.oto_adet, uyari = null;
  if p_oto then n := oyun.plk_oto_siparis(s.id, m.kod, oyun.simdi()); end if; delete from oyun.genel_onbellek where anahtar = 'crs_vitrin';
  return jsonb_build_object('siparis', n);
end $f$;
-- Kendi makam odasındaki "Kapına gelen arabalar" şeridi
create or replace function public.carsi_gelenler() returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.crs_oyuncu(); g date := (oyun.simdi() at time zone 'Europe/Istanbul')::date;
begin
  if not oyun.uzaktan_modul_acik('araba') then return jsonb_build_object('bugun', 0, 'l', '[]'::jsonb); end if;
  return jsonb_build_object('bugun', (select count(*) from oyun.plk_gelis x where x.ev = p.id and x.gun = g), 'l', coalesce((select jsonb_agg(jsonb_build_object('kisi', oyun.crs_kisi(x.konuk), 'zaman', x.zaman, 'model', x.model, 'renk', x.renk, 'plaka', x.plaka, 'tur', x.tur) order by x.zaman desc) from (select * from oyun.plk_gelis q where q.ev = p.id and q.gun >= g - 7 order by q.zaman desc limit 8) x), '[]'));
end $f$;

-- ------------------------------------------------------------------ 10 dakikada bir: süresi biten kira stoğa döner, para bulan otomatik siparişler verilir
create or replace function oyun.plk_bayi_tick() returns int language plpgsql set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); r record; n int := 0;
begin
  for r in select x.id, x.sirket_id, x.user_id, x.model, x.kira_maliyet, m.urun, m.ad, m.fiyat from oyun.crs_arac x join oyun.plk_model m on m.kod = x.model where x.kira_bitis <= t order by x.kira_bitis limit 300 loop
    begin
      if r.sirket_id is not null then perform pg_advisory_xact_lock(98763, hashtext(r.sirket_id::text)); end if;
      delete from oyun.crs_arac where id = r.id; if not found then continue; end if;
      if exists (select 1 from oyun.sirketler where id = r.sirket_id and aktif and sektor = 'oto_galeri') then
        insert into oyun.npc_stok(sirket_id, urun, adet, alis_ortalama, satis_fiyati) values (r.sirket_id, r.urun, 1, coalesce(r.kira_maliyet, 0), r.fiyat)
          on conflict (sirket_id, urun) do update set alis_ortalama = round((oyun.npc_stok.adet * oyun.npc_stok.alis_ortalama + excluded.alis_ortalama) / (oyun.npc_stok.adet + 1), 2), adet = oyun.npc_stok.adet + 1, son_guncelleme = now();
      end if;
      perform oyun.bildir(r.user_id, format('%s kiranın süresi bitti, araba galeriye döndü. Plakan sende duruyor.', r.ad), t); n := n + 1;
    exception when others then raise warning 'plk_bayi kira %: %', r.id, sqlerrm; end;
  end loop;
  for r in select b.sirket_id, b.model from oyun.plk_bayi b join oyun.plk_model m on m.kod = b.model left join oyun.npc_stok x on x.sirket_id = b.sirket_id and x.urun = m.urun where b.oto_acik and coalesce(x.adet, 0) <= b.oto_esik order by random() limit 300 loop
    begin
      perform pg_advisory_xact_lock(98763, hashtext(r.sirket_id::text)); perform 1 from oyun.sirketler where id = r.sirket_id for update; n := n + oyun.plk_oto_siparis(r.sirket_id, r.model, t);
    exception when others then raise warning 'plk_bayi siparis %: %', r.sirket_id, sqlerrm; end;
  end loop;
  return n;
end $f$;
insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif) select 'oto_bayi', 'select oyun.plk_bayi_tick()', 10, 4, 206, true where not exists (select 1 from oyun.zamanlayici_adim where adim = 'oto_bayi');

do $g$ declare f regprocedure; begin
  alter table oyun.plk_bayi enable row level security; revoke all on oyun.plk_bayi from public, anon, authenticated;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname in ('carsi_galeriler','carsi_arac_yeni','carsi_arac_kirala','carsi_arac_al','carsi_arac_sat','carsi_bayi','carsi_bayi_ayar','carsi_gelenler') loop execute format('revoke all on function %s from public, anon', f); execute format('grant execute on function %s to authenticated, service_role', f); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and p.proname like 'plk\_%' loop execute format('revoke all on function %s from public, anon, authenticated', f); end loop;
end $g$;
notify pgrst, 'reload schema';
