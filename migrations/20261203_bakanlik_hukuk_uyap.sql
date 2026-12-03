-- 03.12.2026 · BAKANLIK HUKUK MÜŞAVİRLİĞİ + KADROLU BAKANLIK AVUKATI + UYAP AVUKAT PORTALI (sürüm 2026.12.03-10)
-- İstek (Ercan): "Bakanlıklar avukatı olmadığı için savunma yapamıyor; maaşlı bakanlık avukatı ya da bakanlık avukatla
-- anlaşabilsin. Mahkeme cezaları, maaşı vs. hepsi bakanlık bütçesinden ödensin. Avukatlar için UYAP tarzı bir sistem ayarla."
--
-- 1) HATA DÜZELTMESİ (kasa birimi): oyun.adliye_kurum_kes bakanlık kasasını TL sanıyordu; bakanlık kasası "milyar" birimindedir
--    (TL = kasa × oyun.pazar_tl_milyar()). 10.000 ₺ ceza bakanlığın bütün kasasını silebiliyordu. Artık TL'ye çevrilerek kesilir.
-- 2) BAKANLIK TARAF OLDUĞU DAVADA BÜTÜN GİDERLER BAKANLIK BÜTÇESİNDEN (bakanlık davalı: davali_kurum_tur='bakanlik';
--    bakanlık davacı: davaci_bakanlik):
--      • avukatlık ücreti (teklif kabulü — mağazadaki uygulamada da, ek düğme gerekmeden),
--      • Baro ücretli görevlendirme ücreti, • istinaf teminatı (bakanlık davalıyken de), • para cezası/tazminat/harç (1. madde).
--    Ödeyen her zaman bakanlık kasasıdır; işlemi yalnız bakan, bakan vekili ya da Cumhurbaşkanı yapabilir. Kasa hareketi
--    bakanlik_hareket'e 'hukuk' türüyle yazılır.
-- 2b) HATA DÜZELTMESİ: oyun.dava_muvekkil_mi kurum davalı dosyada (davali boş) NULL dönüyordu; 'not NULL' her avukatı ele
--    ediyordu → Baro bakanlık/kurum dosyalarına avukat bulamıyordu ("görev alabilecek avukat yok"). Artık her zaman true/false.
-- 3) TEMSİL: bakanlık davacı dosyasında müvekkil artık davayı açan kişi değil, bakanlığın o anki yetkilisidir (bakan değişince
--    yeni bakan dosyayı yürütür). Bakan vekili (bakanlık boşken yürütme) de bakanlık adına işlem yapar.
-- 4) KADROLU BAKANLIK AVUKATI (Av.K. m.12, kamu avukatlığı): bakan/CB ruhsatlı avukata aylık maaşla kadro teklif eder (sınırlar tarifede),
--    avukat kabul eder. Maaş her gün 1/30 olarak bakanlık kasasından ödenir; kasa 3 gün üst üste ödeyemezse kadro biter.
--    Kadrolu avukat bakanlığın açık ve yeni bütün dosyalarına kendiliğinden vekil olur (en az dosyası olana), savunma ve istinafı yapar.
--    Kadrolu avukat serbest dava alamaz (Baro görevlendirmesi hariç) ve kendi bakanlığına karşı hiçbir dosyada vekil olamaz.
--    Bakanlık başına kadro (varsayılan 3), maaş alt/üst sınırı ve teklif süresi Yönetim Portalı tarifesinden değişir.
-- 5) UYAP AVUKAT PORTALI: uyap_portal() — dosyalarım (sıradaki işlem), süre takvimi, tebligatlar, teklifler, kadro, kazanç.
-- Oyuncu verisi değişmez; yalnız yeni tablo/sütun, create or replace ve oyun._yama. Tekrar çalıştırmak güvenlidir.

-- ---------------------------------------------------------------- 0) Tarife
insert into oyun.tarife(kod, deger, birim, kategori, ad, aciklama, sira) values
 ('bakanlik_avukat_kadro', 3, 'kişi', 'kural', 'Bakanlık başına kadrolu avukat', 'Bir bakanlığın aynı anda en çok kaç kadrolu avukatı olabilir', 100),
 ('bakanlik_avukat_maas_min', 60000, 'tl', 'ucret', 'Bakanlık avukatı aylık maaş alt sınırı', 'Maaş her gün 1/30 olarak bakanlık kasasından ödenir', 100),
 ('bakanlik_avukat_maas_max', 250000, 'tl', 'ucret', 'Bakanlık avukatı aylık maaş üst sınırı', 'Bakan bu aralıkta maaş belirler', 100),
 ('bakanlik_avukat_teklif_saat', 48, 'saat', 'kural', 'Bakanlık avukatlığı teklif süresi', 'Avukat bu süre içinde yanıt vermezse teklif düşer', 100),
 ('bakanlik_avukat_odenmeyen_gun', 3, 'gün', 'kural', 'Maaşı ödenemeyen kadronun bitmesi', 'Kasa üst üste bu kadar gün maaş ödeyemezse kadro sona erer', 100)
on conflict (kod) do nothing;

-- ---------------------------------------------------------------- 1) Yardımcılar
create or replace function oyun.bakanlik_tl_birim() returns numeric language sql stable set search_path to '' as $f$
  select coalesce(nullif(oyun.pazar_tl_milyar(), 0), 1000000)
$f$;

create or replace function oyun.bakanlik_kasa_tl(p_kod text) returns numeric language sql stable set search_path to '' as $f$
  select floor(greatest(k.kasa, 0) * oyun.bakanlik_tl_birim()) from oyun.bakanlik_kasa k where k.kod = p_kod
$f$;

-- Bakanlık kasasından TL cinsinden ödeme. p_kismi=false: yetmezse hata; true: ne varsa öder. Ödenen TL'yi döner.
create or replace function oyun.bakanlik_hukuk_ode(p_kod text, p_tl numeric, p_aciklama text, p_kismi boolean default false)
returns numeric language plpgsql set search_path to '' as $f$
declare b numeric := oyun.bakanlik_tl_birim(); v numeric; n numeric; istenen numeric := round(coalesce(p_tl, 0)); ad text;
begin
  if istenen <= 0 or p_kod is null then return 0; end if;
  select k.kasa into v from oyun.bakanlik_kasa k where k.kod = p_kod for update;
  if v is null then raise exception 'Bakanlık kasası bulunamadı.'; end if;
  n := least(floor(greatest(v, 0) * b), istenen);
  if not p_kismi and n < istenen then
    select x.ad into ad from oyun.bakanliklar x where x.kod = p_kod;
    raise exception '% kasasında yeterli ödenek yok (% ₺ gerekli, kasada % ₺ var). Cumhurbaşkanlığından ek ödenek isteyebilirsin.',
      coalesce(ad, 'Bakanlık'), oyun.tl(istenen), oyun.tl(floor(greatest(v, 0) * b));
  end if;
  if n <= 0 then return 0; end if;
  perform oyun.bm_neden('hukuk', left(coalesce(p_aciklama, 'Hukuk gideri'), 300));
  update oyun.bakanlik_kasa set kasa = kasa - n / b where kod = p_kod;
  perform oyun.bm_neden(null, null);
  return n;
end $f$;

-- Davanın o tarafı bir bakanlıksa bakanlık kodu
create or replace function oyun.dava_bakanlik(d oyun.adliye_davalar, p_taraf text) returns text language sql stable set search_path to '' as $f$
  select case when p_taraf = 'davali' and d.davali_kurum_tur = 'bakanlik' then d.davali_kurum_id
              when p_taraf = 'davaci' and d.davaci_bakanlik is not null then d.davaci_bakanlik end
$f$;

-- Bakanlığı şu an temsil eden kişi: bakan, yoksa yürütme (CB) — müvekkil kaydı için
create or replace function oyun.bakanlik_temsilci(p_kod text) returns uuid language sql stable set search_path to '' as $f$
  select case when p_kod is null then null else coalesce(
    (select m.user_id from oyun.makamlar m where m.tur = 'bakan' and m.bakanlik = p_kod and m.bit is null order by m.bas desc limit 1),
    oyun.yurutme_user()) end
$f$;

create or replace function oyun.dava_taraf_ad(d oyun.adliye_davalar, p_taraf text) returns text language sql stable set search_path to '' as $f$
  select case when p_taraf = 'davaci' then coalesce(
      (select b.ad from oyun.bakanliklar b where b.kod = d.davaci_bakanlik),
      (select pa.ad from oyun.partiler pa where pa.id = d.davaci_parti), oyun.kad(d.davaci))
    else coalesce(oyun.kad(d.davali), (select pa.ad from oyun.partiler pa where pa.id = d.davali_parti), d.davali_kurum_ad) end
$f$;

-- ---------------------------------------------------------------- 2) Yetki ve müvekkil
create or replace function oyun.adliye_kurum_yetkili(p_tur text, p_id text, p_user uuid)
 returns boolean language plpgsql stable set search_path to '' as $function$
declare k bigint;
begin
 if p_tur is null or p_id is null or p_user is null then return false; end if;
 if p_tur in ('sirket','dernek','belediye','makam','gazete') then
  if p_id !~ '^[0-9]{1,18}$' then return false; end if;
  k:=p_id::bigint;
 end if;
 case p_tur
 when 'sirket' then return exists(select 1 from oyun.sirketler s where s.id=k and
  (s.yonetici=p_user or (s.yonetici is null and s.kurucu=p_user) or
  exists(select 1 from oyun.sirket_ortaklari o where o.sirket_id=s.id and o.user_id=p_user and o.pay>0)));
 when 'dernek' then return exists(select 1 from oyun.dernekler d where d.id=k and
  (d.baskan=p_user or (d.baskan is null and d.kurucu=p_user)));
 when 'belediye' then return exists(select 1 from oyun.makamlar m where m.il_id=k and m.tur='bel' and m.bit is null and m.user_id=p_user);
 when 'makam' then return exists(select 1 from oyun.makamlar m where m.id=k and m.bit is null and m.user_id=p_user);
 when 'bakanlik' then return oyun.bm_yetki(p_user,p_id) is not null /*BH_YETKI*/
  or exists(select 1 from oyun.makamlar m where m.tur='cb' and m.bit is null and m.user_id=p_user);
 when 'gazete' then return exists(select 1 from oyun.oyuncu_gazeteleri g where g.id=k and g.sahip=p_user);
 else return false;
 end case;
 return false;
end $function$;

create or replace function oyun.dava_muvekkil_mi(d oyun.adliye_davalar, p_taraf text, u uuid)
 returns boolean language sql stable set search_path to '' as $f$
 select coalesce(case when u is null then false   /*BH_NULL: kurum davalıda d.davali boş → NULL dönüyordu; Baro hiçbir avukatı uygun bulamıyordu */
  when p_taraf='davaci' then case when d.davaci_bakanlik is not null /*BH_DAVACI*/
       then oyun.adliye_kurum_yetkili('bakanlik',d.davaci_bakanlik,u)
       else (d.davaci is not distinct from u or exists(select 1 from oyun.partiler pa where pa.id=d.davaci_parti and pa.gb=u)) end
  when p_taraf='davali' then (d.davali is not distinct from u or exists(select 1 from oyun.partiler pa where pa.id=d.davali_parti and pa.gb=u)
     or (d.davali_kurum_tur is not null and oyun.adliye_kurum_yetkili(d.davali_kurum_tur,d.davali_kurum_id,u)))
  else false end, false)
$f$;

-- ---------------------------------------------------------------- 3) Para: ceza, ücret, Baro, istinaf
create or replace function oyun.adliye_kurum_kes(p_tur text, p_id text, p_tutar numeric)
 returns numeric language plpgsql set search_path to '' as $function$
declare k bigint; v numeric; n numeric;
begin
 if p_tutar is null or p_tutar<=0 or p_tur='makam' then return 0; end if;
 if p_tur='bakanlik' then   -- BH_KES: bakanlık kasası milyar biriminde; TL'ye çevrilerek kesilir
  return oyun.bakanlik_hukuk_ode(p_id, p_tutar, 'Mahkeme kararı tahsilatı (ceza/tazminat/harç)', true);
 end if;
 if p_tur in ('sirket','dernek','belediye','gazete') then k:=p_id::bigint; end if;
 case p_tur
 when 'sirket' then select greatest(coalesce(kasa,0),0) into v from oyun.sirketler where id=k for update;
 when 'dernek' then select greatest(coalesce(kasa,0),0) into v from oyun.dernekler where id=k for update;
 when 'belediye' then select greatest(coalesce(kasa,0),0) into v from oyun.il_durum where il_id=k for update;
 when 'gazete' then select greatest(coalesce(kasa,0),0) into v from oyun.oyuncu_gazeteleri where id=k for update;
 else return 0;
 end case;
 n:=least(coalesce(v,0),p_tutar);
 if n<=0 then return 0; end if;
 case p_tur
 when 'sirket' then update oyun.sirketler set kasa=kasa-n where id=k;
 when 'dernek' then update oyun.dernekler set kasa=kasa-n where id=k;
 when 'belediye' then update oyun.il_durum set kasa=kasa-n where il_id=k;
 when 'gazete' then update oyun.oyuncu_gazeteleri set kasa=kasa-n where id=k;
 end case;
 return n;
end $function$;

create or replace function oyun.hukuk_ucret_tahsil(p_user uuid, d oyun.adliye_davalar, p_taraf text, p_tutar numeric, p_aciklama text, t timestamp with time zone)
 returns void language plpgsql set search_path to '' as $function$
declare kaynak text := nullif(current_setting('oyun.ucret_kaynak', true), ''); v_parti bigint; k bigint; tutar numeric := round(p_tutar); v_bak text;
begin
  if tutar is null or tutar <= 0 then return; end if;
  -- BH_UCRET: bakanlık tarafında ücret her zaman bakanlık bütçesinden (kişisel cüzdandan değil)
  v_bak := oyun.dava_bakanlik(d, p_taraf);
  if v_bak is not null then
    if not oyun.adliye_kurum_yetkili('bakanlik', v_bak, p_user) then
      raise exception 'Bakanlık adına avukatlık ücretini yalnız bakan, bakan vekili ya da Cumhurbaşkanı onaylayabilir.'; end if;
    perform oyun.bakanlik_hukuk_ode(v_bak, tutar, p_aciklama);
    return;
  end if;
  if kaynak = 'kurum' then
    v_parti := case when p_taraf = 'davali' then d.davali_parti else d.davaci_parti end;
    if v_parti is not null then
      if not exists (select 1 from oyun.partiler pa where pa.id = v_parti and not pa.kapali and pa.gb = p_user) then
        raise exception 'Parti kasasından avukatlık ücretini yalnız genel başkan ödeyebilir.'; end if;
      update oyun.partiler set kasa = kasa - tutar where id = v_parti and kasa >= tutar;
      if not found then raise exception 'Parti kasasında avukatlık ücreti için yeterli para yok (% ₺ gerekli).', oyun.tl(tutar); end if;
      insert into oyun.parti_hareket(parti_id, zaman, tutar, aciklama, tur) values (v_parti, t, -tutar, p_aciklama, 'hukuk');
      return;
    elsif p_taraf = 'davali' and d.davali_kurum_tur = 'sirket' and d.davali_kurum_id ~ '^[0-9]{1,18}$' then
      k := d.davali_kurum_id::bigint;
      if not oyun.sirket_yonetici_mi(k, p_user) then raise exception 'Şirket kasasından avukatlık ücretini yalnız şirket yöneticisi ödeyebilir.'; end if;
      update oyun.sirketler set kasa = kasa - tutar where id = k and kasa >= tutar;
      if not found then raise exception 'Şirket kasasında avukatlık ücreti için yeterli para yok (% ₺ gerekli).', oyun.tl(tutar); end if;
      insert into oyun.sirket_hareket(sirket_id, zaman, tutar, aciklama) values (k, t, -tutar, p_aciklama);
      return;
    else
      raise exception 'Bu dosyada ücret kurum kasasından ödenemez; cüzdanından ödeyebilirsin.';
    end if;
  end if;
  perform oyun.para_islem(p_user, -tutar, 'adliye', p_aciklama, t);
end $function$;

-- Baro ücretli görevlendirme: bakanlık tarafında bakanlık kasasından
select oyun._yama('oyun.baro_gorevlendir(bigint,uuid,uuid,text,boolean)',
  $a$  perform oyun.para_islem(y.talep_eden,-v_ucret,'adliye',format('Dava #%s Baro avukat görevlendirme ücreti',d.id),t);$a$,
  $b$  if oyun.dava_bakanlik(d,y.taraf) is not null then /*BH_BARO*/
   v_ucret:=oyun.bakanlik_hukuk_ode(oyun.dava_bakanlik(d,y.taraf),v_ucret,format('Dava #%s Baro avukat görevlendirme ücreti',d.id),true);
  else
   perform oyun.para_islem(y.talep_eden,-v_ucret,'adliye',format('Dava #%s Baro avukat görevlendirme ücreti',d.id),t);
  end if;$b$,
  $c$BH_BARO$c$, true);
select oyun._yama('oyun.baro_gorevlendir(bigint,uuid,uuid,text,boolean)',
  $a$case when y.ucretli then oyun.tl(v_ucret)||' ₺ görevlendirme ücreti cüzdanınızdan ödendi'$a$,
  $b$case when y.ucretli then oyun.tl(v_ucret)||case when oyun.dava_bakanlik(d,y.taraf) is not null then ' ₺ görevlendirme ücreti bakanlık bütçesinden ödendi' else ' ₺ görevlendirme ücreti cüzdanınızdan ödendi' end$b$,
  $c$bakanlık bütçesinden ödendi$c$, true);

-- Baro talebi: bakanlık tarafında cüzdan değil bakanlık kasası aranır
select oyun._yama('public.baro_adli_yardim_iste(bigint,text)',
  $a$ if v_ucretli and coalesce(para,0)<b.adli_yardim_ucret then$a$,
  $b$ if v_ucretli and oyun.dava_bakanlik(d,tr) is not null and coalesce(oyun.bakanlik_kasa_tl(oyun.dava_bakanlik(d,tr)),0)<b.adli_yardim_ucret then /*BH_BARO_ISTE*/
  raise exception 'Bakanlık kasasında Baro görevlendirme ücreti (% ₺) için yeterli ödenek yok.',oyun.tl(b.adli_yardim_ucret);
 end if;
 if v_ucretli and oyun.dava_bakanlik(d,tr) is null and coalesce(para,0)<b.adli_yardim_ucret then$b$,
  $c$BH_BARO_ISTE$c$, true);
select oyun._yama('public.baro_adli_yardim_iste(bigint,text)',
  $a$baro tarifesi ücreti cüzdanından ödenecek; 3 saat içinde başkan atamazsa sistem otomatik atar.',oyun.tl(b.adli_yardim_ucret))$a$,
  $b$baro tarifesi ücreti %s ödenecek; 3 saat içinde başkan atamazsa sistem otomatik atar.',oyun.tl(b.adli_yardim_ucret),case when oyun.dava_bakanlik(d,tr) is not null then 'bakanlık bütçesinden' else 'cüzdanından' end)$b$,
  $c$then 'bakanlık bütçesinden' else 'cüzdanından'$c$, true);

-- İstinaf teminatı: bakanlık davalıyken de bakanlık kasasından (davacıyken zaten öyleydi)
select oyun._yama('public.adliye_istinaf(bigint,text)',
  $a$else v_user:=p.id; end if;$a$,
  $b$elsif d.davali_kurum_tur='bakanlik' then v_bak:=d.davali_kurum_id; /*BH_IST*/
  else v_user:=p.id; end if;$b$,
  $c$BH_IST$c$, true);

-- Avukatın istinafı: bakanlık dosyasında bakanlığı şu an temsil eden kişi adına
select oyun._yama('public.avukat_istinaf(bigint,text)',
  $a$onceki:=oyun.vekil_basla(v.muvekkil,p.id);$a$,
  $b$onceki:=oyun.vekil_basla(coalesce(case when oyun.dava_bakanlik(d,tr) is not null then oyun.bakanlik_temsilci(oyun.dava_bakanlik(d,tr)) end,v.muvekkil),p.id); /*BH_AVIST*/$b$,
  $c$BH_AVIST$c$, true);

-- Bakanlık davacı dosyasında davayı açan bakan "kişi" sayılmaz (adli yardım hakkı, kişisel savunma kartı)
select oyun._yama('public.baro_dava_bilgi(bigint)',
  $a$tr:=case when d.davaci=p.id and d.davaci_parti is null then 'davaci'$a$,
  $b$tr:=case when d.davaci=p.id and d.davaci_parti is null and d.davaci_bakanlik is null /*BH_KISI*/ then 'davaci'$b$,
  $c$BH_KISI$c$, true);
select oyun._yama('public.baro_adli_yardim_iste(bigint,text)',
  $a$ kisi:=(tr='davali' and d.davali=p.id) or (tr='davaci' and d.davaci=p.id and d.davaci_parti is null);$a$,
  $b$ kisi:=(tr='davali' and d.davali=p.id) or (tr='davaci' and d.davaci=p.id and d.davaci_parti is null and d.davaci_bakanlik is null /*BH_KISI2*/);$b$,
  $c$BH_KISI2$c$, true);

-- ---------------------------------------------------------------- 4) Kadrolu bakanlık avukatı
create table if not exists oyun.bakanlik_avukat(
  id bigserial primary key,
  bakanlik text not null references oyun.bakanliklar(kod),
  avukat_id uuid not null references oyun.profiller(id),
  maas_aylik numeric not null check (maas_aylik > 0 and maas_aylik < 1000000000),
  durum text not null default 'teklif' check (durum in ('teklif','aktif','bitti','ret','iptal')),
  teklif_eden uuid references oyun.profiller(id),
  not_metni text,
  olusturma timestamptz not null default now(),
  baslangic timestamptz, bitis timestamptz, bitis_neden text,
  son_odeme date, odenmeyen_gun int not null default 0, toplam_odenen numeric not null default 0
);
create unique index if not exists bakanlik_avukat_aktif_tek on oyun.bakanlik_avukat(avukat_id) where durum = 'aktif';
create unique index if not exists bakanlik_avukat_teklif_tek on oyun.bakanlik_avukat(bakanlik, avukat_id) where durum = 'teklif';
create index if not exists bakanlik_avukat_bakanlik_idx on oyun.bakanlik_avukat(bakanlik, durum);
alter table oyun.bakanlik_avukat enable row level security;

create table if not exists oyun.bakanlik_avukat_odeme(
  id bigserial primary key,
  kadro_id bigint not null references oyun.bakanlik_avukat(id),
  gun date not null,
  tutar numeric not null default 0,
  odendi boolean not null default true,
  zaman timestamptz not null default now(),
  unique (kadro_id, gun)
);
alter table oyun.bakanlik_avukat_odeme enable row level security;

create or replace function oyun.bakanlik_avukat_kadrosu(u uuid) returns text language sql stable set search_path to '' as $f$
  select b.bakanlik from oyun.bakanlik_avukat b where b.avukat_id = u and b.durum = 'aktif' limit 1
$f$;

-- Kadrolu avukatın bu dosyada vekil olmasının engeli (null = engel yok)
create or replace function oyun.bakanlik_avukat_engel(u uuid, d oyun.adliye_davalar, p_taraf text, p_kaynak text default null)
returns text language plpgsql stable set search_path to '' as $f$
declare k text := oyun.bakanlik_avukat_kadrosu(u); ad text;
begin
  if k is null then return null; end if;
  select x.ad into ad from oyun.bakanliklar x where x.kod = k;
  if oyun.dava_bakanlik(d, case when p_taraf = 'davaci' then 'davali' else 'davaci' end) = k then
    return format('%s kadrolu avukatı olarak kendi bakanlığına karşı dosyada vekil olamazsın.', ad); end if;
  if coalesce(p_kaynak, '') in ('bakanlik', 'baro') or oyun.dava_bakanlik(d, p_taraf) = k then return null; end if;
  return format('%s kadrolu avukatısın: kamu avukatları serbest dava alamaz (Avukatlık Kanunu m.12). Yalnız bakanlığının dosyalarına ve Baro görevlendirmelerine bakabilirsin; serbest çalışmak için UYAP › Kadrom bölümünden istifa et.', ad);
end $f$;

create or replace function oyun.tg_bakanlik_avukat_vekalet() returns trigger language plpgsql set search_path to '' as $f$
declare d oyun.adliye_davalar; e text;
begin
  if oyun.bakanlik_avukat_kadrosu(new.avukat_id) is null then return new; end if;
  select * into d from oyun.adliye_davalar where id = new.dava_id;
  e := oyun.bakanlik_avukat_engel(new.avukat_id, d, new.taraf, coalesce(new.kaynak, nullif(current_setting('oyun.vekalet_kaynak', true), '')));
  if e is not null then raise exception '%', e; end if;
  return new;
end $f$;
drop trigger if exists bakanlik_avukat_vekalet on oyun.avukat_vekaletleri;
create trigger bakanlik_avukat_vekalet before insert on oyun.avukat_vekaletleri for each row execute function oyun.tg_bakanlik_avukat_vekalet();

-- Teklif verirken erken ve açık mesaj
select oyun._yama('public.avukat_teklif_ver(bigint,text,numeric,numeric,text)',
  $a$ if d.id is null or d.durum<>'acik' then raise exception 'Açık dava bulunamadı.'; end if;$a$,
  $b$ if d.id is null or d.durum<>'acik' then raise exception 'Açık dava bulunamadı.'; end if;
 engel:=oyun.bakanlik_avukat_engel(p.id,d,p_taraf,null); if engel is not null then raise exception '%',engel; end if; /*BH_TEKLIF*/$b$,
  $c$BH_TEKLIF$c$, true);

-- Baro otomatik atamada kadrolu avukat kendi bakanlığına karşı seçilmez
select oyun._yama('oyun.baro_adli_yardim_otomatik(timestamp with time zone)',
  $a$     and oyun.gozalti_aktif(u.user_id) is null$a$,
  $b$     and oyun.gozalti_aktif(u.user_id) is null
     and oyun.bakanlik_avukat_engel(u.user_id,d,y.taraf,'baro') is null /*BH_BARO_OTO*/$b$,
  $c$BH_BARO_OTO$c$, true);

-- Bakanlık dosyasına kadrolu avukatı vekil yap (p_avukat boşsa en az dosyası olan). Vekil zaten varsa dokunmaz.
create or replace function oyun.bakanlik_avukat_ata(p_dava bigint, p_taraf text, p_avukat uuid default null)
returns uuid language plpgsql set search_path to '' as $f$
declare d oyun.adliye_davalar; k text; a uuid; m uuid; tid bigint; ad text; t timestamptz := oyun.simdi();
begin
  select * into d from oyun.adliye_davalar where id = p_dava for update;
  if d.id is null or not (d.durum = 'acik' or (d.durum = 'karar' and not d.kesin and d.karar <> 'dusme')) then return null; end if;
  k := oyun.dava_bakanlik(d, p_taraf);
  if k is null then return null; end if;
  if exists (select 1 from oyun.avukat_vekaletleri v where v.dava_id = d.id and v.taraf = p_taraf and v.aktif) then return null; end if;
  select b.avukat_id into a from oyun.bakanlik_avukat b
   where b.bakanlik = k and b.durum = 'aktif' and (p_avukat is null or b.avukat_id = p_avukat)
     and oyun.avukat_mi(b.avukat_id)
     and b.avukat_id is distinct from d.davali and b.avukat_id is distinct from d.davaci
     and not oyun.dava_muvekkil_mi(d, 'davaci', b.avukat_id) and not oyun.dava_muvekkil_mi(d, 'davali', b.avukat_id)
     and not exists (select 1 from oyun.avukat_vekaletleri v where v.dava_id = d.id and v.aktif and v.avukat_id = b.avukat_id)
   order by (select count(*) from oyun.avukat_vekaletleri v2 join oyun.adliye_davalar d2 on d2.id = v2.dava_id
              where v2.avukat_id = b.avukat_id and v2.aktif and d2.durum = 'acik'), b.baslangic, b.id
   limit 1;
  if a is null then return null; end if;
  select x.ad into ad from oyun.bakanliklar x where x.kod = k;
  m := coalesce(oyun.bakanlik_temsilci(k),
        (select b.teklif_eden from oyun.bakanlik_avukat b where b.bakanlik = k and b.avukat_id = a and b.durum = 'aktif' limit 1), a);
  insert into oyun.avukat_teklifleri(dava_id, avukat_id, taraf, tutar, prim_orani, aciklama, durum, kabul_at)
  values (d.id, a, p_taraf, 0, 0, left('Kadrolu bakanlık avukatı · ' || coalesce(ad, k), 500), 'kabul', now()) returning id into tid;
  perform set_config('oyun.vekalet_kaynak', 'bakanlik', true);
  insert into oyun.avukat_vekaletleri(teklif_id, dava_id, avukat_id, muvekkil, taraf, ucret, prim_orani, kaynak)
  values (tid, d.id, a, m, p_taraf, 0, 0, 'bakanlik');
  perform set_config('oyun.vekalet_kaynak', '', true);
  update oyun.avukat_teklifleri set durum = 'iptal' where dava_id = d.id and taraf = p_taraf and id <> tid and durum = 'bekliyor';
  update oyun.baro_adli_yardim set durum = 'iptal', karar_gerekce = 'Bakanlığın kadrolu avukatı dosyayı üstlendi', karar_at = now()
   where dava_id = d.id and taraf = p_taraf and durum = 'bekliyor';
  perform oyun.avukat_sure_koru(d.id, p_taraf, t, 12);
  perform oyun.bildir(a, format('UYAP: %s adına Dava #%s dosyasına %s vekili olarak atandın. Süreler UYAP › Takvim''de.', coalesce(ad, k), d.id,
    case p_taraf when 'davali' then 'davalı' else 'davacı' end), t);
  if m is distinct from a then
    perform oyun.bildir(m, format('Dava #%s: %s kadrolu avukatı Av. %s dosyayı üstlendi.', d.id, coalesce(ad, k), oyun.kad(a)), t); end if;
  return a;
end $f$;

-- Yeni bakanlık davası açılınca kadrolu avukat kendiliğinden vekil olur
create or replace function oyun.tg_bakanlik_dava_avukat() returns trigger language plpgsql set search_path to '' as $f$
begin
  begin
    if new.davali_kurum_tur = 'bakanlik' then perform oyun.bakanlik_avukat_ata(new.id, 'davali', null); end if;
    if new.davaci_bakanlik is not null then perform oyun.bakanlik_avukat_ata(new.id, 'davaci', null); end if;
  exception when others then raise warning 'tg_bakanlik_dava_avukat #%: %', new.id, sqlerrm;
  end;
  return null;
end $f$;
drop trigger if exists bakanlik_dava_avukat on oyun.adliye_davalar;
create trigger bakanlik_dava_avukat after insert on oyun.adliye_davalar for each row execute function oyun.tg_bakanlik_dava_avukat();

-- Bakanlığın vekilsiz açık dosyalarına kadrolu avukat ata (kabulde ve zamanlayıcıda)
create or replace function oyun.bakanlik_dosyalari_ata(p_kod text) returns int language plpgsql set search_path to '' as $f$
declare r record; n int := 0;
begin
  for r in select x.id, tr.taraf from oyun.adliye_davalar x
     cross join lateral (values ('davali'), ('davaci')) tr(taraf)
    where (x.durum = 'acik' or (x.durum = 'karar' and not x.kesin and x.karar <> 'dusme' and coalesce(x.istinaf_son, now()) > now()))
      and ((tr.taraf = 'davali' and x.davali_kurum_tur = 'bakanlik' and x.davali_kurum_id = p_kod)
        or (tr.taraf = 'davaci' and x.davaci_bakanlik = p_kod))
      and not exists (select 1 from oyun.avukat_vekaletleri v where v.dava_id = x.id and v.taraf = tr.taraf and v.aktif)
    order by x.id limit 40 loop
    begin
      if oyun.bakanlik_avukat_ata(r.id, r.taraf, null) is not null then n := n + 1; end if;
    exception when others then raise warning 'bakanlik_dosyalari_ata #%: %', r.id, sqlerrm;
    end;
  end loop;
  return n;
end $f$;

-- Kadroyu bitir: bakanlık dosyalarındaki vekâleti kapanır, dosya başka kadrolu avukata geçer
create or replace function oyun.bakanlik_avukat_bitir(p_id bigint, p_neden text) returns void language plpgsql set search_path to '' as $f$
declare b oyun.bakanlik_avukat; v record; ad text; t timestamptz := oyun.simdi();
begin
  select * into b from oyun.bakanlik_avukat where id = p_id for update;
  if b.id is null or b.durum <> 'aktif' then return; end if;
  update oyun.bakanlik_avukat set durum = 'bitti', bitis = t, bitis_neden = left(p_neden, 300) where id = b.id;
  select x.ad into ad from oyun.bakanliklar x where x.kod = b.bakanlik;
  for v in select x.id, x.dava_id, x.taraf from oyun.avukat_vekaletleri x join oyun.adliye_davalar d on d.id = x.dava_id
    where x.avukat_id = b.avukat_id and x.aktif and x.kaynak = 'bakanlik' and (d.durum = 'acik' or (d.durum = 'karar' and not d.kesin)) loop
    update oyun.avukat_vekaletleri set aktif = false, iptal_at = now() where id = v.id;
    perform oyun.avukat_sure_koru(v.dava_id, v.taraf, t, 24);
    perform oyun.bakanlik_avukat_ata(v.dava_id, v.taraf, null);
  end loop;
  perform oyun.bildir(b.avukat_id, format('%s kadrolu avukatlığın sona erdi: %s. Serbest avukatlığa dönebilirsin.', coalesce(ad, b.bakanlik), p_neden), t);
  perform oyun.bildir(oyun.bakanlik_temsilci(b.bakanlik), format('%s: Av. %s''in kadrosu sona erdi (%s). Vekilsiz kalan dosyalar UYAP''ta ve Hukuk Müşavirliği ekranında görünür.',
    coalesce(ad, b.bakanlik), oyun.kad(b.avukat_id), p_neden), t);
end $f$;

-- Zamanlayıcı: günlük maaş (1/30), süresi dolan teklifler, ruhsatı düşen kadrolar, vekilsiz dosyalar
create or replace function oyun.bakanlik_avukat_tick() returns void language plpgsql set search_path to '' as $f$
declare b oyun.bakanlik_avukat; t timestamptz := oyun.simdi(); gun date := (oyun.simdi() at time zone 'Europe/Istanbul')::date;
        gunluk numeric; odenen numeric; ad text; r record; esik int := oyun.gozalti_ayar('bakanlik_avukat_odenmeyen_gun', 3)::int;
begin
  for r in update oyun.bakanlik_avukat x set durum = 'iptal', bitis = t, bitis_neden = 'Teklif süresi doldu'
     where x.durum = 'teklif' and x.olusturma < t - make_interval(hours => oyun.gozalti_ayar('bakanlik_avukat_teklif_saat', 48)::int)
     returning x.teklif_eden, x.avukat_id, x.bakanlik loop
    perform oyun.bildir(r.teklif_eden, format('Bakanlık avukatlığı teklifin süresinde yanıtlanmadı ve düştü (Av. %s).', oyun.kad(r.avukat_id)), t);
  end loop;
  for b in select * from oyun.bakanlik_avukat where durum = 'aktif' order by id loop
    begin
      if not oyun.avukat_mi(b.avukat_id) then
        perform oyun.bakanlik_avukat_bitir(b.id, coalesce(oyun.avukat_engel(b.avukat_id), 'Avukatlık mesleğini icra edemiyor'));
        continue;
      end if;
      if b.son_odeme is not null and b.son_odeme >= gun then continue; end if;
      if (t at time zone 'Europe/Istanbul')::time < time '09:00' then continue; end if;   -- maaş günü 09.00'da
      select x.ad into ad from oyun.bakanliklar x where x.kod = b.bakanlik;
      gunluk := round(b.maas_aylik / 30);
      begin
        odenen := oyun.bakanlik_hukuk_ode(b.bakanlik, gunluk, format('Kadrolu avukat maaşı · Av. %s', oyun.kad(b.avukat_id)));
        perform oyun.para_islem(b.avukat_id, odenen, 'maas', format('%s kadrolu avukat maaşı (günlük)', coalesce(ad, b.bakanlik)), t);
        update oyun.bakanlik_avukat set son_odeme = gun, odenmeyen_gun = 0, toplam_odenen = toplam_odenen + odenen where id = b.id;
        insert into oyun.bakanlik_avukat_odeme(kadro_id, gun, tutar, odendi) values (b.id, gun, odenen, true) on conflict do nothing;
      exception when others then
        update oyun.bakanlik_avukat set son_odeme = gun, odenmeyen_gun = odenmeyen_gun + 1 where id = b.id;
        insert into oyun.bakanlik_avukat_odeme(kadro_id, gun, tutar, odendi) values (b.id, gun, 0, false) on conflict do nothing;
        if b.odenmeyen_gun + 1 >= esik then
          perform oyun.bakanlik_avukat_bitir(b.id, format('bakanlık kasası %s gün üst üste maaş ödeyemedi', esik));
        else
          perform oyun.bildir(b.avukat_id, format('%s bugünkü maaşını (%s ₺) kasada ödenek olmadığı için ödeyemedi. %s gün üst üste ödenmezse kadro sona erer.', coalesce(ad, b.bakanlik), oyun.tl(gunluk), esik), t);
          perform oyun.bildir(oyun.bakanlik_temsilci(b.bakanlik), format('%s kasası kadrolu avukat Av. %s''in maaşını (%s ₺) ödeyemedi. Ek ödenek iste ya da maaşı düşür.', coalesce(ad, b.bakanlik), oyun.kad(b.avukat_id), oyun.tl(gunluk)), t);
        end if;
      end;
    exception when others then raise warning 'bakanlik_avukat_tick #%: %', b.id, sqlerrm;
    end;
  end loop;
  for r in select distinct bakanlik from oyun.bakanlik_avukat where durum = 'aktif' loop
    perform oyun.bakanlik_dosyalari_ata(r.bakanlik);
  end loop;
end $f$;

do $$ begin
  if exists (select 1 from pg_extension where extname = 'pg_cron') then
    perform cron.schedule('bakanlik-avukat', '*/15 * * * *', 'select oyun.bakanlik_avukat_tick()');
  end if;
exception when others then raise warning 'bakanlik-avukat zamanlayıcı: %', sqlerrm;
end $$;

-- ---------------------------------------------------------------- 5) RPC: Bakanlık Hukuk Müşavirliği
create or replace function oyun.bh_bakanliklarim(u uuid) returns table(kod text, ad text) language sql stable set search_path to '' as $f$
  select b.kod, b.ad from oyun.bakanliklar b where b.aktif and oyun.adliye_kurum_yetkili('bakanlik', b.kod, u) order by b.sira
$f$;

create or replace function public.bakanlik_hukuk_panel(p_bakanlik text default null) returns jsonb
language plpgsql stable security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); k text; ad text; kadro int := oyun.gozalti_ayar('bakanlik_avukat_kadro', 3)::int;
begin
  select x.kod, x.ad into k, ad from oyun.bh_bakanliklarim(p.id) x where p_bakanlik is null or x.kod = p_bakanlik limit 1;
  if k is null then
    return jsonb_build_object('yetkili', false, 'bakanliklar', '[]'::jsonb);
  end if;
  return jsonb_build_object(
    'yetkili', true, 'kod', k, 'ad', ad,
    'bakanliklar', (select coalesce(jsonb_agg(jsonb_build_object('kod', x.kod, 'ad', x.ad)), '[]'::jsonb) from oyun.bh_bakanliklarim(p.id) x),
    'kasa_tl', oyun.bakanlik_kasa_tl(k),
    'ayar', jsonb_build_object('kadro', kadro, 'maas_min', oyun.gozalti_ayar('bakanlik_avukat_maas_min', 60000),
       'maas_max', oyun.gozalti_ayar('bakanlik_avukat_maas_max', 250000), 'teklif_saat', oyun.gozalti_ayar('bakanlik_avukat_teklif_saat', 48)),
    'kadro', (select coalesce(jsonb_agg(jsonb_build_object('id', b.id, 'avukat', oyun.kad(b.avukat_id), 'durum', b.durum, 'maas_aylik', b.maas_aylik,
        'gunluk', round(b.maas_aylik / 30), 'baslangic', b.baslangic, 'olusturma', b.olusturma, 'toplam_odenen', b.toplam_odenen,
        'odenmeyen_gun', b.odenmeyen_gun, 'calisabilir', oyun.avukat_mi(b.avukat_id),
        'acik_dosya', (select count(*) from oyun.avukat_vekaletleri v join oyun.adliye_davalar d on d.id = v.dava_id
                       where v.avukat_id = b.avukat_id and v.aktif and v.kaynak = 'bakanlik' and d.durum = 'acik'))
        order by (b.durum = 'aktif') desc, b.id), '[]'::jsonb)
      from oyun.bakanlik_avukat b where b.bakanlik = k and b.durum in ('aktif', 'teklif')),
    'gecmis', (select coalesce(jsonb_agg(jsonb_build_object('avukat', oyun.kad(b.avukat_id), 'durum', b.durum, 'bitis', b.bitis, 'neden', b.bitis_neden) order by b.id desc), '[]'::jsonb)
      from (select * from oyun.bakanlik_avukat b where b.bakanlik = k and b.durum in ('bitti', 'ret', 'iptal') order by b.id desc limit 8) b),
    'davalar', (select coalesce(jsonb_agg(z.j order by z.sira, z.id desc), '[]'::jsonb) from (
       select d.id, case when d.durum = 'acik' then 0 when not d.kesin then 1 else 2 end sira,
         jsonb_build_object('id', d.id, 'tur', d.tur, 'taraf', tr.taraf, 'karsi', oyun.dava_taraf_ad(d, case when tr.taraf = 'davali' then 'davaci' else 'davali' end),
           'durum', d.durum, 'karar', d.karar, 'kesin', d.kesin, 'acilis', d.acilis, 'savunma_son', d.savunma_son, 'karar_son', d.karar_son,
           'istinaf_son', d.istinaf_son, 'savunma_geldi', d.savunma_geldi,
           'istinafta', exists (select 1 from oyun.adliye_istinaf i where i.dava_id = d.id),
           'vekil', (select oyun.kad(v.avukat_id) from oyun.avukat_vekaletleri v where v.dava_id = d.id and v.taraf = tr.taraf and v.aktif order by v.id desc limit 1),
           'vekil_kaynak', (select v.kaynak from oyun.avukat_vekaletleri v where v.dava_id = d.id and v.taraf = tr.taraf and v.aktif order by v.id desc limit 1),
           'teklif', (select count(*) from oyun.avukat_teklifleri t where t.dava_id = d.id and t.taraf = tr.taraf and t.durum = 'bekliyor')) j
       from oyun.adliye_davalar d cross join lateral (values ('davali'), ('davaci')) tr(taraf)
       where ((tr.taraf = 'davali' and d.davali_kurum_tur = 'bakanlik' and d.davali_kurum_id = k) or (tr.taraf = 'davaci' and d.davaci_bakanlik = k))
         and (d.durum = 'acik' or not d.kesin or d.karar_at > now() - interval '7 days')
       order by d.id desc limit 40) z),
    'giderler', jsonb_build_object(
       'son30_tl', (select round(coalesce(sum(-h.tutar), 0) * oyun.bakanlik_tl_birim()) from oyun.bakanlik_hareket h where h.kod = k and h.tur = 'hukuk' and h.tutar < 0 and h.zaman > now() - interval '30 days'),
       'liste', (select coalesce(jsonb_agg(jsonb_build_object('zaman', h.zaman, 'tl', round(-h.tutar * oyun.bakanlik_tl_birim()), 'aciklama', h.aciklama) order by h.id desc), '[]'::jsonb)
         from (select * from oyun.bakanlik_hareket h where h.kod = k and h.tur = 'hukuk' order by h.id desc limit 15) h))
  );
end $f$;

create or replace function public.bakanlik_avukat_adaylari(p_ara text default '') returns jsonb
language plpgsql stable security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); a text := lower(btrim(coalesce(p_ara, '')));
begin
  if not exists (select 1 from oyun.bh_bakanliklarim(p.id)) then raise exception 'Bu ekranı yalnız bakan, bakan vekili ya da Cumhurbaşkanı kullanabilir.'; end if;
  return (select coalesce(jsonb_agg(z.j), '[]'::jsonb) from (
    select jsonb_build_object('kad', q.kad, 'ad', oyun.kad(q.id),
      'buro', (select hb.ad from oyun.hukuk_buro_uyeleri y join oyun.hukuk_burolari hb on hb.id = y.buro_id where y.avukat_id = q.id and y.durum = 'aktif' and hb.aktif limit 1),
      'acik_dosya', (select count(*) from oyun.avukat_vekaletleri v join oyun.adliye_davalar d on d.id = v.dava_id where v.avukat_id = q.id and v.aktif and d.durum = 'acik'),
      'sicil', u.sicil_no) j
    from oyun.baro_uyeleri u join oyun.profiller q on q.id = u.user_id
    where u.durum = 'aktif' and not q.yasakli and oyun.avukat_mi(q.id) and oyun.bakanlik_avukat_kadrosu(q.id) is null and q.id <> p.id
      and (a = '' or lower(q.kad) like '%' || a || '%' or lower(coalesce(q.ad_soyad, '')) like '%' || a || '%')
    order by u.sicil_no limit 20) z);
end $f$;

create or replace function public.bakanlik_avukat_teklif(p_bakanlik text, p_kad text, p_maas numeric, p_not text default '') returns jsonb
language plpgsql security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); q oyun.profiller; ad text; n int; yid bigint; t timestamptz := oyun.simdi();
        mn numeric := oyun.gozalti_ayar('bakanlik_avukat_maas_min', 60000); mx numeric := oyun.gozalti_ayar('bakanlik_avukat_maas_max', 250000);
begin
  if not oyun.adliye_kurum_yetkili('bakanlik', p_bakanlik, p.id) then raise exception 'Bu bakanlık adına kadro teklifi yalnız bakan, bakan vekili ya da Cumhurbaşkanı yapabilir.'; end if;
  select x.ad into ad from oyun.bakanliklar x where x.kod = p_bakanlik and x.aktif;
  if ad is null then raise exception 'Bakanlık bulunamadı.'; end if;
  if p_maas is null or p_maas <> trunc(p_maas) or p_maas < mn or p_maas > mx then
    raise exception 'Aylık maaş % ₺ ile % ₺ arasında tam sayı olmalı.', oyun.tl(mn), oyun.tl(mx); end if;
  select * into q from oyun.profiller where lower(kad) = lower(btrim(coalesce(p_kad, ''))) and not yasakli;
  if q.id is null then raise exception 'Avukat bulunamadı.'; end if;
  if q.id = p.id then raise exception 'Kendine kadro teklif edemezsin.'; end if;
  if not oyun.avukat_mi(q.id) then raise exception 'Av. % şu anda mesleği icra edemiyor: %', q.kad, coalesce(oyun.avukat_engel(q.id), ''); end if;
  if oyun.bakanlik_avukat_kadrosu(q.id) is not null then raise exception 'Bu avukat zaten bir bakanlığın kadrosunda.'; end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('bakanlik_avukat:' || p_bakanlik));
  select count(*) into n from oyun.bakanlik_avukat where bakanlik = p_bakanlik and durum in ('aktif', 'teklif');
  if n >= oyun.gozalti_ayar('bakanlik_avukat_kadro', 3) then
    raise exception '% en çok % kadrolu avukat çalıştırabilir (bekleyen teklifler dahil).', ad, oyun.gozalti_ayar('bakanlik_avukat_kadro', 3)::int; end if;
  if exists (select 1 from oyun.bakanlik_avukat where bakanlik = p_bakanlik and avukat_id = q.id and durum = 'teklif') then raise exception 'Bu avukata bekleyen bir teklifin var.'; end if;
  if (select count(*) from oyun.bakanlik_avukat where teklif_eden = p.id and olusturma > t - interval '24 hours') >= 10 then raise exception 'Günde en çok 10 kadro teklifi yapılabilir.'; end if;
  insert into oyun.bakanlik_avukat(bakanlik, avukat_id, maas_aylik, teklif_eden, not_metni) values (p_bakanlik, q.id, p_maas, p.id, nullif(left(btrim(coalesce(p_not, '')), 500), ''))
    returning id into yid;
  perform oyun.bildir(q.id, format('UYAP: %s seni aylık %s ₺ maaşla kadrolu avukat olarak çalışmaya davet etti. %s saat içinde Adliye › UYAP › Kadrom bölümünden yanıtla. Kadrolu avukat serbest dava alamaz.',
    ad, oyun.tl(p_maas), oyun.gozalti_ayar('bakanlik_avukat_teklif_saat', 48)::int), t);
  return jsonb_build_object('tamam', true, 'id', yid);
end $f$;

create or replace function public.bakanlik_avukat_yanit(p_id bigint, p_kabul boolean) returns jsonb
language plpgsql security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); b oyun.bakanlik_avukat; ad text; n int; t timestamptz := oyun.simdi(); ata int := 0;
begin
  select * into b from oyun.bakanlik_avukat where id = p_id for update;
  if b.id is null or b.avukat_id <> p.id or b.durum <> 'teklif' then raise exception 'Bekleyen kadro teklifi bulunamadı.'; end if;
  select x.ad into ad from oyun.bakanliklar x where x.kod = b.bakanlik;
  if not coalesce(p_kabul, false) then
    update oyun.bakanlik_avukat set durum = 'ret', bitis = t, bitis_neden = 'Avukat reddetti' where id = b.id;
    perform oyun.bildir(b.teklif_eden, format('Av. %s, %s kadro teklifini reddetti.', p.kad, coalesce(ad, b.bakanlik)), t);
    return jsonb_build_object('durum', 'ret');
  end if;
  if not oyun.avukat_mi(p.id) then raise exception '%', coalesce(oyun.avukat_engel(p.id), 'Mesleği icra edemiyorsun.'); end if;
  if oyun.bakanlik_avukat_kadrosu(p.id) is not null then raise exception 'Zaten bir bakanlığın kadrosundasın.'; end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('bakanlik_avukat:' || b.bakanlik));
  select count(*) into n from oyun.bakanlik_avukat where bakanlik = b.bakanlik and durum = 'aktif';
  if n >= oyun.gozalti_ayar('bakanlik_avukat_kadro', 3) then raise exception '% kadrosu doldu.', ad; end if;
  if exists (select 1 from oyun.avukat_vekaletleri v join oyun.adliye_davalar d on d.id = v.dava_id
             where v.avukat_id = p.id and v.aktif and (d.durum = 'acik' or not d.kesin) and oyun.bakanlik_avukat_engel_karsi(d, v.taraf, b.bakanlik)) then
    raise exception 'Bu bakanlığa karşı süren bir dosyada vekilsin; o dosya bitmeden bu bakanlığın kadrosuna giremezsin.'; end if;
  update oyun.bakanlik_avukat set durum = 'aktif', baslangic = t where id = b.id;
  update oyun.bakanlik_avukat set durum = 'iptal', bitis = t, bitis_neden = 'Avukat başka bakanlığın kadrosuna girdi' where avukat_id = p.id and durum = 'teklif' and id <> b.id;
  -- Kamu avukatı serbest iş almaz: bekleyen serbest tekliflerin düşer (süren dosyaların sürer)
  update oyun.avukat_teklifleri t2 set durum = 'iptal' where t2.avukat_id = p.id and t2.durum = 'bekliyor';
  ata := oyun.bakanlik_dosyalari_ata(b.bakanlik);
  perform oyun.bildir(b.teklif_eden, format('Av. %s %s kadrosuna katıldı (aylık %s ₺).%s', p.kad, coalesce(ad, b.bakanlik), oyun.tl(b.maas_aylik),
    case when ata > 0 then format(' Vekilsiz %s dosyaya kendiliğinden atandı.', ata) else '' end), t);
  perform oyun.olay('makam', format('Av. %s, %s kadrolu avukatı oldu.', p.kad, coalesce(ad, b.bakanlik)), null, null, t);
  return jsonb_build_object('durum', 'aktif', 'atanan_dosya', ata);
end $f$;

create or replace function oyun.bakanlik_avukat_engel_karsi(d oyun.adliye_davalar, p_taraf text, p_kod text) returns boolean language sql stable set search_path to '' as $f$
  select oyun.dava_bakanlik(d, case when p_taraf = 'davaci' then 'davali' else 'davaci' end) is not distinct from p_kod and p_kod is not null
$f$;

create or replace function public.bakanlik_avukat_teklif_geri(p_id bigint) returns jsonb
language plpgsql security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); b oyun.bakanlik_avukat;
begin
  select * into b from oyun.bakanlik_avukat where id = p_id for update;
  if b.id is null or b.durum <> 'teklif' or not oyun.adliye_kurum_yetkili('bakanlik', b.bakanlik, p.id) then raise exception 'Geri alınabilecek teklif bulunamadı.'; end if;
  update oyun.bakanlik_avukat set durum = 'iptal', bitis = oyun.simdi(), bitis_neden = 'Bakanlık teklifi geri aldı' where id = b.id;
  return jsonb_build_object('tamam', true);
end $f$;

create or replace function public.bakanlik_avukat_maas(p_id bigint, p_maas numeric) returns jsonb
language plpgsql security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); b oyun.bakanlik_avukat;
        mn numeric := oyun.gozalti_ayar('bakanlik_avukat_maas_min', 60000); mx numeric := oyun.gozalti_ayar('bakanlik_avukat_maas_max', 250000);
begin
  select * into b from oyun.bakanlik_avukat where id = p_id for update;
  if b.id is null or b.durum not in ('aktif', 'teklif') or not oyun.adliye_kurum_yetkili('bakanlik', b.bakanlik, p.id) then raise exception 'Kadro bulunamadı.'; end if;
  if p_maas is null or p_maas <> trunc(p_maas) or p_maas < mn or p_maas > mx then raise exception 'Aylık maaş % ₺ ile % ₺ arasında tam sayı olmalı.', oyun.tl(mn), oyun.tl(mx); end if;
  update oyun.bakanlik_avukat set maas_aylik = p_maas where id = b.id;
  if b.durum = 'aktif' then perform oyun.bildir(b.avukat_id, format('Bakanlık avukatlığı maaşın aylık %s ₺ olarak güncellendi (bir sonraki ödemeden geçerli).', oyun.tl(p_maas)), oyun.simdi()); end if;
  return jsonb_build_object('tamam', true);
end $f$;

create or replace function public.bakanlik_avukat_gorevden_al(p_id bigint, p_gerekce text default '') returns jsonb
language plpgsql security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); b oyun.bakanlik_avukat;
begin
  select * into b from oyun.bakanlik_avukat where id = p_id;
  if b.id is null or b.durum <> 'aktif' or not oyun.adliye_kurum_yetkili('bakanlik', b.bakanlik, p.id) then raise exception 'Aktif kadro bulunamadı.'; end if;
  perform oyun.bakanlik_avukat_bitir(b.id, coalesce(nullif(left(btrim(coalesce(p_gerekce, '')), 200), ''), 'bakanlık görevine son verdi'));
  return jsonb_build_object('tamam', true);
end $f$;

create or replace function public.bakanlik_avukat_istifa() returns jsonb
language plpgsql security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); b oyun.bakanlik_avukat;
begin
  select * into b from oyun.bakanlik_avukat where avukat_id = p.id and durum = 'aktif';
  if b.id is null then raise exception 'Bir bakanlığın kadrosunda değilsin.'; end if;
  perform oyun.bakanlik_avukat_bitir(b.id, 'avukat istifa etti');
  return jsonb_build_object('tamam', true);
end $f$;

-- Bakan bir dosyayı belirli kadrolu avukata verir (dosyada sözleşmeli/Baro avukatı varsa dokunulmaz)
create or replace function public.bakanlik_dava_avukat_ata(p_dava bigint, p_kad text) returns jsonb
language plpgsql security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); d oyun.adliye_davalar; tr text; k text; q uuid; v oyun.avukat_vekaletleri; r uuid;
begin
  select * into d from oyun.adliye_davalar where id = p_dava for update;
  if d.id is null then raise exception 'Dava bulunamadı.'; end if;
  tr := case when d.davali_kurum_tur = 'bakanlik' and oyun.adliye_kurum_yetkili('bakanlik', d.davali_kurum_id, p.id) then 'davali'
             when d.davaci_bakanlik is not null and oyun.adliye_kurum_yetkili('bakanlik', d.davaci_bakanlik, p.id) then 'davaci' end;
  if tr is null then raise exception 'Bu dosyada bakanlık adına işlem yetkin yok.'; end if;
  k := oyun.dava_bakanlik(d, tr);
  select b.avukat_id into q from oyun.bakanlik_avukat b join oyun.profiller x on x.id = b.avukat_id
   where b.bakanlik = k and b.durum = 'aktif' and lower(x.kad) = lower(btrim(coalesce(p_kad, '')));
  if q is null then raise exception 'Bu avukat bakanlığın kadrosunda değil.'; end if;
  select * into v from oyun.avukat_vekaletleri where dava_id = d.id and taraf = tr and aktif order by id desc limit 1;
  if v.id is not null and v.avukat_id = q then raise exception 'Dosya zaten bu avukatta.'; end if;
  if v.id is not null and coalesce(v.kaynak, '') <> 'bakanlik' then raise exception 'Bu dosyada sözleşmeli ya da Baro görevlendirmesi bir avukat var; kadrolu avukata devredilemez.'; end if;
  if v.id is not null then update oyun.avukat_vekaletleri set aktif = false, iptal_at = now() where id = v.id;
    perform oyun.bildir(v.avukat_id, format('UYAP: Dava #%s dosyası bakanlıkça Av. %s''e devredildi.', d.id, oyun.kad(q)), oyun.simdi()); end if;
  r := oyun.bakanlik_avukat_ata(d.id, tr, q);
  if r is null then raise exception 'Avukat bu dosyaya atanamadı (dosya kapalı ya da avukat bu dosyada taraf/karşı taraf vekili).'; end if;
  return jsonb_build_object('tamam', true);
end $f$;

-- ---------------------------------------------------------------- 6) UYAP Avukat Portalı
create or replace function public.uyap_portal() returns jsonb
language plpgsql stable security definer set search_path to '' as $f$
declare p oyun.profiller := oyun.profilim(); bu oyun.baro_uyeleri; kb oyun.bakanlik_avukat; dos jsonb; t timestamptz := now();
begin
  select * into bu from oyun.baro_uyeleri where user_id = p.id;
  select * into kb from oyun.bakanlik_avukat where avukat_id = p.id and durum = 'aktif';
  select coalesce(jsonb_agg(z.j order by z.oncelik, z.son nulls last, z.id desc), '[]'::jsonb) into dos from (
    select d.id, v.aktif,
      case when not v.aktif or (d.durum = 'karar' and d.kesin) then 3
           when d.durum = 'acik' and v.taraf = 'davali' and not exists (select 1 from oyun.avukat_savunmalar s where s.vekalet_id = v.id) then 0
           when d.durum = 'karar' and not d.kesin and (case when d.karar = 'beraat' then 'davaci' else 'davali' end) = v.taraf
                and not exists (select 1 from oyun.adliye_istinaf i where i.dava_id = d.id) and coalesce(d.istinaf_son, t) > t then 0
           when d.durum = 'acik' then 1 else 2 end oncelik,
      case when d.durum = 'acik' and v.taraf = 'davali' and not exists (select 1 from oyun.avukat_savunmalar s where s.vekalet_id = v.id) then d.savunma_son
           when d.durum = 'acik' then d.karar_son
           when d.durum = 'karar' and not d.kesin then d.istinaf_son end son,
      jsonb_build_object('id', d.id, 'vekalet', v.id, 'aktif', v.aktif, 'taraf', v.taraf, 'tur', d.tur,
        'muvekkil', oyun.dava_taraf_ad(d, v.taraf), 'karsi', oyun.dava_taraf_ad(d, case when v.taraf = 'davali' then 'davaci' else 'davali' end),
        'kurum', case when oyun.dava_bakanlik(d, v.taraf) is not null then 'bakanlik' when (v.taraf = 'davali' and d.davali_kurum_tur is not null) then d.davali_kurum_tur
                      when (v.taraf = 'davali' and d.davali_parti is not null) or (v.taraf = 'davaci' and d.davaci_parti is not null) then 'parti' end,
        'kaynak', coalesce(v.kaynak, 'sozlesme'), 'ucret', v.ucret, 'prim', v.prim_orani, 'vekalet_tarih', v.tarih,
        'durum', d.durum, 'karar', d.karar, 'kesin', d.kesin, 'acilis', d.acilis, 'savunma_son', d.savunma_son, 'karar_son', d.karar_son, 'istinaf_son', d.istinaf_son,
        'iddia', left(d.iddia, 280),
        'savunma_verdim', exists (select 1 from oyun.avukat_savunmalar s where s.vekalet_id = v.id),
        'beyan_sayi', (select count(*) from oyun.adliye_beyan b where b.dava_id = d.id),
        'son_hareket', (select max(b.zaman) from oyun.adliye_beyan b where b.dava_id = d.id),
        'istinaf', (select jsonb_build_object('durum', i.durum, 'bas', i.bas, 'bit', i.bit) from oyun.adliye_istinaf i where i.dava_id = d.id),
        'kaybeden', case when d.durum = 'karar' then case when d.karar = 'beraat' then 'davaci' else 'davali' end end) j
    from oyun.avukat_vekaletleri v join oyun.adliye_davalar d on d.id = v.dava_id
    where v.avukat_id = p.id and (v.aktif or v.iptal_at > t - interval '14 days' or (d.karar_at > t - interval '14 days'))
    order by v.id desc limit 80) z;
  return jsonb_build_object(
    'avukat', jsonb_build_object('kad', p.kad, 'ad', oyun.kad(p.id), 'ruhsatli', oyun.avukat_ruhsatli(p.id), 'calisabilir', oyun.avukat_mi(p.id),
       'engel', oyun.avukat_engel(p.id), 'buro_engel', oyun.avukat_buro_engel(p.id), 'sicil', bu.sicil_no, 'baro', bu.durum,
       'buro', (select hb.ad from oyun.hukuk_buro_uyeleri y join oyun.hukuk_burolari hb on hb.id = y.buro_id where y.avukat_id = p.id and y.durum = 'aktif' and hb.aktif limit 1)),
    'kadro', case when kb.id is null then null else jsonb_build_object('id', kb.id, 'bakanlik', kb.bakanlik, 'ad', (select x.ad from oyun.bakanliklar x where x.kod = kb.bakanlik),
       'maas_aylik', kb.maas_aylik, 'gunluk', round(kb.maas_aylik / 30), 'baslangic', kb.baslangic, 'toplam_odenen', kb.toplam_odenen, 'odenmeyen_gun', kb.odenmeyen_gun,
       'son_odemeler', (select coalesce(jsonb_agg(jsonb_build_object('gun', o.gun, 'tutar', o.tutar, 'odendi', o.odendi) order by o.gun desc), '[]'::jsonb)
          from (select * from oyun.bakanlik_avukat_odeme o where o.kadro_id = kb.id order by o.gun desc limit 7) o)) end,
    'kadro_teklifleri', (select coalesce(jsonb_agg(jsonb_build_object('id', b.id, 'bakanlik', (select x.ad from oyun.bakanliklar x where x.kod = b.bakanlik),
         'maas_aylik', b.maas_aylik, 'gunluk', round(b.maas_aylik / 30), 'teklif_eden', oyun.kad(b.teklif_eden), 'not', b.not_metni, 'olusturma', b.olusturma,
         'son', b.olusturma + make_interval(hours => oyun.gozalti_ayar('bakanlik_avukat_teklif_saat', 48)::int)) order by b.id desc), '[]'::jsonb)
       from oyun.bakanlik_avukat b where b.avukat_id = p.id and b.durum = 'teklif'),
    'dosyalar', dos,
    'tebligat', (select coalesce(jsonb_agg(e.j order by e.zaman desc), '[]'::jsonb) from (
        select x.zaman, jsonb_build_object('zaman', x.zaman, 'dava', x.dava_id, 'tur', 'beyan', 'baslik',
          case x.rol when 'avukat' then 'Avukat dilekçesi' when 'davali' then 'Davalı beyanı' when 'davaci' then 'Davacı beyanı' when 'ilgili' then 'İlgili beyanı' else 'Evrak' end || ' · ' || coalesce(oyun.kad(x.yazar), ''),
          'metin', left(x.metin, 180)) j
        from oyun.adliye_beyan x where x.yazar <> p.id and x.zaman > t - interval '14 days'
          and x.dava_id in (select v.dava_id from oyun.avukat_vekaletleri v where v.avukat_id = p.id and (v.aktif or v.iptal_at > t - interval '14 days'))
        union all
        select d.karar_at, jsonb_build_object('zaman', d.karar_at, 'dava', d.id, 'tur', 'karar', 'baslik', 'Karar tebliği · ' || coalesce(d.karar, ''), 'metin', left(coalesce(d.gerekce, ''), 180))
        from oyun.adliye_davalar d where d.karar_at > t - interval '14 days'
          and d.id in (select v.dava_id from oyun.avukat_vekaletleri v where v.avukat_id = p.id)
        union all
        select i.bas, jsonb_build_object('zaman', i.bas, 'dava', i.dava_id, 'tur', 'istinaf', 'baslik', 'İstinaf başvurusu', 'metin', left(coalesce(i.gerekce, ''), 180))
        from oyun.adliye_istinaf i where i.bas > t - interval '14 days'
          and i.dava_id in (select v.dava_id from oyun.avukat_vekaletleri v where v.avukat_id = p.id)
        union all
        select v.tarih, jsonb_build_object('zaman', v.tarih, 'dava', v.dava_id, 'tur', 'vekalet', 'baslik',
          case coalesce(v.kaynak, '') when 'bakanlik' then 'Bakanlık dosyası atandı' when 'baro' then 'Baro görevlendirmesi' else 'Vekâlet sözleşmesi kuruldu' end, 'metin', '') j
        from oyun.avukat_vekaletleri v where v.avukat_id = p.id and v.tarih > t - interval '14 days'
        order by 1 desc limit 40) e),
    'teklifler', (select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'dava', x.dava_id, 'taraf', x.taraf, 'tutar', x.tutar, 'prim', x.prim_orani, 'olusturma', x.olusturma) order by x.id desc), '[]'::jsonb)
       from (select * from oyun.avukat_teklifleri x where x.avukat_id = p.id and x.durum = 'bekliyor' order by x.id desc limit 20) x),
    'kazanc', jsonb_build_object(
       'vekalet_30', (select coalesce(sum(v.ucret), 0) from oyun.avukat_vekaletleri v where v.avukat_id = p.id and v.tarih > t - interval '30 days'),
       'maas_30', (select coalesce(sum(o.tutar), 0) from oyun.bakanlik_avukat_odeme o join oyun.bakanlik_avukat b on b.id = o.kadro_id where b.avukat_id = p.id and o.gun > (t - interval '30 days')::date),
       'aktif_dosya', (select count(*) from oyun.avukat_vekaletleri v join oyun.adliye_davalar d on d.id = v.dava_id where v.avukat_id = p.id and v.aktif and d.durum = 'acik'),
       'karara_baglanan_30', (select count(*) from oyun.avukat_vekaletleri v join oyun.adliye_davalar d on d.id = v.dava_id where v.avukat_id = p.id and d.karar_at > t - interval '30 days'))
  );
end $f$;

-- ---------------------------------------------------------------- 7) RPC yüzeyi
do $$
declare f text;
begin
  foreach f in array array['bakanlik_hukuk_panel(text)','bakanlik_avukat_adaylari(text)','bakanlik_avukat_teklif(text,text,numeric,text)',
    'bakanlik_avukat_yanit(bigint,boolean)','bakanlik_avukat_teklif_geri(bigint)','bakanlik_avukat_maas(bigint,numeric)',
    'bakanlik_avukat_gorevden_al(bigint,text)','bakanlik_avukat_istifa()','bakanlik_dava_avukat_ata(bigint,text)','uyap_portal()'] loop
    execute format('revoke all on function public.%s from public, anon', f);
    execute format('grant execute on function public.%s to authenticated', f);
  end loop;
end $$;
