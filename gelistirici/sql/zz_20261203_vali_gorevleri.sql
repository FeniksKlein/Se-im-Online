-- =====================================================================
--  03.12.2026 · VALİLİK GÖREV MASASI, VALİ UNVANI VE VALİLİK KÜRSÜ HESABI (sürüm 2026.12.03-13)
--  İstek (Ercan): "Valilerin sosyal medyadan yazması olsun, adlarının yanında her yerde X valisi yazsın.
--                  Valilere çok kapsamlı görevler tanımla, canlıya al."
--
--  1) Unvan: görevdeki valinin unvanı her yerde (sohbet, Kürsü, profil, listeler) önce "<İl> Valisi" ile
--     başlar; başka bir görevi varsa " · " ile arkasına eklenir (ör. "Bolu Valisi · Türkiye Odalar Birliği
--     Başkanı"). oyun.unvan_hesap sarmalayıcı olur, eski gövde oyun.unvan_hesap_asil'e taşınır
--     (/* yuk_kalkani */ işareti: sonraki _yama'lar asıl gövdeye uygulanır).
--  2) Kürsü: vali, Kürsü'de kişisel hesabının yanında "T.C. <İl> Valiliği" kurumsal kimliğiyle paylaşım,
--     yanıt ve alıntı yapabilir (kursu_kurum_yetkileri'ne 'valilik' eklenir; mağazadaki uygulama da görür).
--  3) CİMER: vatandaş il valiliklerine başvurabilir (hedef 'valilik'); başvuru o ilin valisine gider,
--     vali yanıtlar. Vali yoksa başvuru atanacak valiyi bekler.
--  4) Görev masası (oyun.vali_gorev): her vali için otomatik görevler, son tarih ve karne.
--       Haftalık   : İl Koordinasyon Kurulu · Haftalık asayiş raporu · Kamu kurumu denetimi
--       Olaya bağlı: Halk eylemi / sendika eylemi (6 sa) · Afet (12 sa) · İldeki miting güvenlik planı
--                    (miting başlamadan) · Seçim güvenliği (oy kapanana kadar) · CİMER başvurusu (72 sa)
--                    · Resmî tören (milli günlerde) · Halk günü (il memnuniyeti %40'ın altındayken, 3 günde bir)
--     Tamamlanan görev il memnuniyeti/gelişimini etkiler, valiye kıdem verir (günde en çok 2).
--     Süresi geçen görev "kaçırıldı" olur; 7 günde 3 kaçırma Cumhurbaşkanı ve İçişleri Bakanı'na bildirilir
--     (ihmal yüzünden görevden alma yok — kalıcı kural).
--     Karne = son 30 gündeki zamanında tamamlanan / (tamamlanan + kaçırılan). Herkese açık.
--     Ayın Valisi: her ayın başında önceki ayın en yüksek karneli valisi (en az 5 görev) +3 kıdem ve haber.
--  5) İl Koordinasyon Kurulu: vali 3 günde bir kurul toplar (2 saat). Davetliler: ilin belediye başkanı,
--     milletvekilleri, ticaret odası başkanı ve partilerin il başkanları. Katılan kıdem alır; kurul sonunda
--     il gelişimi katılıma göre artar.
--  6) İl emirleri genişler: Afet tatbikatı, Trafik denetimi, Piyasa denetimi, Kış tedbirleri (6 saat kuralı aynı).
--  Oyuncu verisi değişmez; tekrar çalıştırmak güvenlidir.
-- =====================================================================

-- ---------------------------------------------------------------- 1) VALİ UNVANI ÖNCE
do $u$
declare d text;
begin
  d := pg_get_functiondef('oyun.unvan_hesap(uuid)'::regprocedure);
  if position('/*VALI_ONCE*/' in d) = 0 then
    -- güncel gövde asıl işlev olur (kurulum yeniden çalışınca da en son gövde taşınır)
    execute replace(d, 'FUNCTION oyun.unvan_hesap(', 'FUNCTION oyun.unvan_hesap_asil(');
  end if;
end $u$;
revoke all on function oyun.unvan_hesap_asil(uuid) from public, anon, authenticated;

create or replace function oyun.unvan_hesap(u uuid) returns text
language sql stable set search_path = '' as $$
  /* yuk_kalkani */ /*VALI_ONCE*/
  select case
    when v.ad is null then a.t
    when a.t is null then v.ad
    when position(v.ad in a.t) > 0 then
      v.ad || coalesce(nullif(' · ' || btrim(replace(replace(a.t, v.ad || ' · ', ''), v.ad, ''), ' ·'), ' · '), '')
    else v.ad || ' · ' || a.t end
  from (select oyun.unvan_hesap_asil(u) t) a,
       (select (select i.ad || ' Valisi' from oyun.icisleri_atama x join oyun.iller i on i.id = x.il_id
                 where x.hedef = u and x.tur = 'vali' and x.durum = 'aktif' and (x.bitis is null or x.bitis > oyun.simdi())
                 order by x.id desc limit 1) ad) v
$$;

-- ---------------------------------------------------------------- 2) KÜRSÜ: VALİLİK KURUMSAL KİMLİĞİ
create or replace function oyun.kursu_kurum_yetkileri(p_user uuid)
 returns table(tur text, kimlik text, ad text, rol text)
 language sql stable set search_path to '' as $function$
  select 'cb'::text, 'turkiye'::text, 'Cumhurbaşkanlığı'::text, 'Cumhurbaşkanı'::text
  from oyun.makamlar m where m.user_id=p_user and m.tur='cb' and m.bit is null
  union all
  select 'tbmm'::text, 'turkiye'::text, 'Türkiye Büyük Millet Meclisi'::text, 'TBMM Başkanı'::text
  from oyun.makamlar m where m.user_id=p_user and m.tur='tbmm' and m.bit is null
  union all
  select 'bakanlik'::text, m.bakanlik::text, coalesce(b.ad, m.bakanlik || ' Bakanlığı'), 'Bakan'::text
  from oyun.makamlar m left join oyun.bakanliklar b on b.kod=m.bakanlik
  where m.user_id=p_user and m.tur='bakan' and m.bit is null and nullif(btrim(m.bakanlik),'') is not null
  union all
  select 'valilik'::text, a.il_id::text, 'T.C. ' || i.ad || ' Valiliği', i.ad || ' Valisi'
  from oyun.icisleri_atama a join oyun.iller i on i.id = a.il_id
  where a.hedef = p_user and a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > oyun.simdi())
  union all
  select 'belediye'::text, m.il_id::text,
    i.ad || case when i.ad in ('Adana','Ankara','Antalya','Aydın','Balıkesir','Bursa','Denizli','Diyarbakır','Erzurum','Eskişehir','Gaziantep','Hatay','İstanbul','İzmir','Kahramanmaraş','Kayseri','Kocaeli','Konya','Malatya','Manisa','Mardin','Mersin','Muğla','Ordu','Sakarya','Samsun','Şanlıurfa','Tekirdağ','Trabzon','Van')
      then ' Büyükşehir Belediyesi' else ' Belediyesi' end, 'Belediye Başkanı'::text
  from oyun.makamlar m join oyun.iller i on i.id=m.il_id
  where m.user_id=p_user and m.tur='bel' and m.bit is null
  union all
  select 'parti'::text, p.id::text, p.ad,
    case when p.gb=p_user then 'Genel Başkan' else 'Genel Başkan Vekili' end::text
  from oyun.partiler p
  where not coalesce(p.kapali,false) and (p.gb=p_user or p.gb_vekil=p_user)
  union all
  select 'dernek'::text, d.id::text, d.ad, 'Dernek Başkanı'::text
  from oyun.dernekler d where d.baskan=p_user and not coalesce(d.kapali,false)
  union all
  select 'tv'::text, k.id::text, k.ad, 'Kanal Sahibi'::text
  from oyun.tv_kanal k where k.sahip=p_user and coalesce(k.aktif,false)
  union all
  select 'gazete'::text, g.id::text, g.ad, 'Gazete Sahibi'::text
  from oyun.oyuncu_gazeteleri g where g.sahip=p_user and coalesce(g.aktif,false)
  union all
  select 'sirket'::text, s.id::text, s.ad, 'Şirket Yetkilisi'::text
  from oyun.sirketler s
  where coalesce(s.aktif,false) and (s.yonetici=p_user or (s.yonetici is null and s.kurucu=p_user))
$function$;

-- valilik paylaşımı da ilin akışında görünür
select oyun._yama('public.kursu_kurumsal_yaz(text,text,text)',
  $a$il_id=case when v.tur='belediye' then$a$, $b$il_id=case when v.tur in ('belediye','valilik') then$b$, $c$('belediye','valilik')$c$, true);
select oyun._yama('public.kursu_kurumsal_ilisik_yaz(text,text,text,text,bigint)',
  $a$il_id=case when yetki.tur='belediye' then$a$, $b$il_id=case when yetki.tur in ('belediye','valilik') then$b$, $c$('belediye','valilik')$c$, true);

-- ---------------------------------------------------------------- 3) CİMER → VALİLİK
do $c$
declare r record;
begin
  for r in select conname, pg_get_constraintdef(oid) d from pg_constraint
            where conrelid = 'oyun.cimer_basvuru'::regclass and contype = 'c'
              and pg_get_constraintdef(oid) like '%hedef%' and pg_get_constraintdef(oid) not like '%valilik%' loop
    execute format('alter table oyun.cimer_basvuru drop constraint %I', r.conname);
  end loop;
end $c$;
do $c2$ begin
  if not exists (select 1 from pg_constraint where conrelid = 'oyun.cimer_basvuru'::regclass and conname = 'cimer_basvuru_hedef_v2') then
    alter table oyun.cimer_basvuru add constraint cimer_basvuru_hedef_v2 check (hedef in ('cb','bakanlik','belediye','mv','valilik'));
  end if;
  if not exists (select 1 from pg_constraint where conrelid = 'oyun.cimer_basvuru'::regclass and conname = 'cimer_basvuru_kurum_v2') then
    alter table oyun.cimer_basvuru add constraint cimer_basvuru_kurum_v2 check (
      (hedef = 'cb' and bakanlik is null and il_id is null) or
      (hedef = 'bakanlik' and bakanlik is not null and il_id is null) or
      (hedef in ('belediye','valilik') and il_id is not null and bakanlik is null) or
      (hedef = 'mv' and mv_user is not null));
  end if;
end $c2$;

create or replace function oyun.cimer_kurum_ad(b oyun.cimer_basvuru) returns text
language sql stable set search_path to '' as $function$
  select case b.hedef
    when 'cb' then 'Cumhurbaşkanlığı'
    when 'bakanlik' then coalesce((select ad from oyun.bakanliklar where kod = b.bakanlik), b.bakanlik)
    when 'belediye' then coalesce((select ad from oyun.iller where id = b.il_id), '') || ' Belediyesi'
    when 'valilik' then coalesce((select ad from oyun.iller where id = b.il_id), '') || ' Valiliği'
    else coalesce(oyun.kad(b.mv_user), '') || ' (Milletvekili)' end
$function$;

create or replace function oyun.cimer_muhatap(b oyun.cimer_basvuru) returns uuid
language sql stable set search_path to '' as $function$
  select case b.hedef
    when 'cb' then (select user_id from oyun.makamlar where tur = 'cb' and bit is null order by bas desc limit 1)
    when 'bakanlik' then coalesce(
        (select user_id from oyun.makamlar where tur = 'bakan' and bakanlik = b.bakanlik and bit is null order by bas desc limit 1),
        (select user_id from oyun.makamlar where tur = 'cb' and bit is null order by bas desc limit 1))   -- boş bakanlığa CB vekâlet eder
    when 'belediye' then (select user_id from oyun.makamlar where tur = 'bel' and il_id = b.il_id and bit is null order by bas desc limit 1)
    when 'valilik' then (oyun.il_valisi(b.il_id)).hedef
    else (select b.mv_user where exists (select 1 from oyun.makamlar where tur = 'mv' and user_id = b.mv_user and bit is null)) end
$function$;

create or replace function public.cimer_basvur(p_hedef text, p_bakanlik text, p_il integer, p_kategori text, p_konu text, p_metin text)
 returns jsonb language plpgsql security definer set search_path to '' as $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); b oyun.cimer_basvuru; k text; m text; muh uuid;
begin
  if p.susturma_bitis is not null and p.susturma_bitis > t then raise exception 'Hesabın şu anda yazamaz (kural ihlali).'; end if;
  if p_hedef not in ('cb', 'bakanlik', 'belediye', 'valilik') then raise exception 'Kurum seç: Cumhurbaşkanlığı, bir bakanlık, bir valilik ya da bir belediye.'; end if;
  if p_hedef = 'bakanlik' and not exists (select 1 from oyun.bakanliklar where kod = p_bakanlik) then raise exception 'Bakanlık seç.'; end if;
  if p_hedef in ('belediye', 'valilik') and not exists (select 1 from oyun.iller where id = p_il) then raise exception 'İl seç.'; end if;
  if p_kategori not in ('sikayet', 'talep', 'oneri', 'bilgi') then raise exception 'Başvuru türü seç.'; end if;
  k := btrim(coalesce(p_konu, '')); m := btrim(coalesce(p_metin, ''));
  if char_length(k) not between 5 and 100 then raise exception 'Konu 5–100 karakter olmalı.'; end if;
  if char_length(m) not between 20 and 5000 then raise exception 'Başvuru metni 20–5000 karakter olmalı.'; end if;
  if oyun.kufurlu(k || ' ' || m) then raise exception 'Başvurunda uygunsuz bir ifade var. Hakaret ve küfür yasaktır.'; end if;
  if (select count(*) from oyun.cimer_basvuru where gonderen = p.id and imza_sayisi is null and zaman > t - interval '24 hours') >= 3 then
    raise exception 'CİMER''e 24 saatte en fazla 3 başvuru yapabilirsin.';
  end if;
  if exists (select 1 from oyun.cimer_basvuru where gonderen = p.id and hedef = p_hedef and imza_sayisi is null
               and bakanlik is not distinct from case when p_hedef = 'bakanlik' then p_bakanlik end
               and il_id is not distinct from case when p_hedef in ('belediye', 'valilik') then p_il::smallint end
               and zaman > t - interval '6 hours') then
    raise exception 'Aynı kuruma 6 saatte bir başvurabilirsin.';
  end if;
  insert into oyun.cimer_basvuru(gonderen, hedef, bakanlik, il_id, kategori, konu, metin, zaman)
  values (p.id, p_hedef, case when p_hedef = 'bakanlik' then p_bakanlik end, case when p_hedef in ('belediye', 'valilik') then p_il end, p_kategori, k, m, t)
  returning * into b;
  muh := oyun.cimer_muhatap(b);
  if muh is not null and muh <> p.id then
    perform oyun.bildir(muh, format('CİMER: %s kurumuna yeni %s başvurusu var — %s', oyun.cimer_kurum_ad(b),
      case p_kategori when 'sikayet' then 'şikâyet' when 'talep' then 'talep' when 'oneri' then 'öneri' else 'bilgi edinme' end, k), t);
  end if;
  return jsonb_build_object('tamam', true, 'id', b.id, 'muhatap_var', muh is not null);
end $function$;

-- CİMER ekranında valilik bilgisi (oyuncunun ilinin valisi) — mevcut alanlara dokunulmaz
select oyun._yama('public.cimer()',
  $a$'il_id', p.il_id),$a$,
  $b$'il_id', p.il_id,
       'vali', (select oyun.kad((oyun.il_valisi(p.il_id)).hedef)) /*CIMER_VALI*/),$b$,
  $c$CIMER_VALI$c$, true);

-- ---------------------------------------------------------------- 4) GÖREV MASASI
create table if not exists oyun.vali_gorev_tur(
  kod text primary key, ad text not null, aciklama text not null, sure_saat int not null default 168,
  rapor_min int not null default 30, secenekler jsonb not null default '[]'::jsonb, sira int not null default 100,
  elle boolean not null default true);
create table if not exists oyun.vali_gorev(
  id bigserial primary key, il_id smallint not null, vali uuid not null, atama_id bigint not null,
  kod text not null, kaynak text not null default 'rutin', kaynak_id bigint not null default 0,
  baslik text not null, aciklama text, olusturma timestamptz not null, son timestamptz not null,
  durum text not null default 'acik' check (durum in ('acik','tamam','kacirildi','iptal')),
  tamam_at timestamptz, secim text, rapor text,
  unique (atama_id, kod, kaynak, kaynak_id));
create index if not exists vali_gorev_vali on oyun.vali_gorev(vali, durum, son);
create index if not exists vali_gorev_acik on oyun.vali_gorev(son) where durum = 'acik';
create index if not exists vali_gorev_il on oyun.vali_gorev(il_id, id desc);
create table if not exists oyun.vali_kurul(
  id bigserial primary key, il_id smallint not null, vali uuid not null, atama_id bigint not null,
  konu text not null, gundem text not null, bas timestamptz not null, bit timestamptz not null,
  durum text not null default 'acik' check (durum in ('acik','bitti')), katilim int not null default 0, sonuc text);
create index if not exists vali_kurul_il on oyun.vali_kurul(il_id, id desc);
create index if not exists vali_kurul_acik on oyun.vali_kurul(bit) where durum = 'acik';
create table if not exists oyun.vali_kurul_uye(
  kurul_id bigint not null, user_id uuid not null, rol text not null, katildi timestamptz, gorus text,
  primary key (kurul_id, user_id));
create index if not exists vali_kurul_uye_u on oyun.vali_kurul_uye(user_id);
create table if not exists oyun.vali_odul(ay date primary key, user_id uuid not null, il_id smallint, karne int, tamam int, zaman timestamptz not null);
create table if not exists oyun.vali_ihmal_bildirim(atama_id bigint not null, gun date not null, primary key (atama_id, gun));
do $r$ declare x text; begin
  foreach x in array array['vali_gorev_tur','vali_gorev','vali_kurul','vali_kurul_uye','vali_odul','vali_ihmal_bildirim'] loop
    execute format('alter table oyun.%I enable row level security', x);
    execute format('revoke all on oyun.%I from anon, authenticated', x);
  end loop;
end $r$;

insert into oyun.vali_gorev_tur(kod, ad, aciklama, sure_saat, rapor_min, secenekler, sira, elle) values
('kurul', 'İl Koordinasyon Kurulu', 'Haftada bir İl Koordinasyon Kurulu''nu topla. Belediye başkanı, milletvekilleri, ticaret odası başkanı ve parti il başkanları davet edilir; kurul bitince görev kendiliğinden tamamlanır.', 168, 0, '[]', 10, false),
('asayis_rapor', 'Haftalık asayiş ve kamu düzeni raporu', 'İlin haftalık asayiş, kamu düzeni ve toplumsal olaylar raporunu İçişleri Bakanlığı''na ve Cumhurbaşkanlığı''na gönder.', 168, 80, '[]', 20, true),
('denetim', 'Kamu kurumu denetimi', 'Haftada bir ildeki kamu hizmetlerini denetle ve denetim raporunu yayımla. Belediye denetiminde belediye başkanına bildirim gider (idari vesayet; ceza değildir).',
  168, 60, '[{"kod":"belediye","ad":"Belediye hizmetleri denetimi","aciklama":"Rapor belediye başkanına iletilir ve yayımlanır","memnuniyet":0.2,"gelisim":0.1,"maliyet":0},
            {"kod":"il_mudurlukleri","ad":"İl müdürlükleri denetimi","aciklama":"Kamu hizmetinde verim","memnuniyet":0,"gelisim":0.3,"maliyet":0},
            {"kod":"piyasa","ad":"Fiyat ve piyasa denetimi","aciklama":"Fahiş fiyat ve stokçuluk denetimi","memnuniyet":0.3,"gelisim":0,"maliyet":0},
            {"kod":"egitim_saglik","ad":"Okul ve hastane denetimi","aciklama":"Eğitim ve sağlık hizmetlerinin yerinde incelenmesi","memnuniyet":0.2,"gelisim":0.1,"maliyet":0}]', 30, true),
('eylem', 'Toplumsal olay: kamu düzenini sağla', 'İlinde halk ya da sendika eylemi var. 6 saat içinde valilik tutumunu belirle ve kamuoyuna açıkla.',
  6, 40, '[{"kod":"diyalog","ad":"Uzlaşma heyeti gönder","aciklama":"Eylemcilerle görüşme ve talepleri dinleme","memnuniyet":0.3,"gelisim":0,"maliyet":50000},
           {"kod":"guvenlik","ad":"Güvenlik önlemlerini artır","aciklama":"Kamu düzeni ve can güvenliği önceliği","memnuniyet":-0.1,"gelisim":0.2,"maliyet":150000},
           {"kod":"aciklama","ad":"Kamuoyu açıklaması yap","aciklama":"Sağduyu çağrısı ve bilgilendirme","memnuniyet":0.1,"gelisim":0,"maliyet":0}]', 40, true),
('afet', 'Afet ve acil durum koordinasyonu', 'İlinde afet yaşandı. 12 saat içinde il afet ve acil durum koordinasyonunu başlat.',
  12, 40, '[{"kod":"afad","ad":"AFAD il koordinasyon merkezini kur","aciklama":"Arama-kurtarma ve barınma koordinasyonu","memnuniyet":0.6,"gelisim":0.1,"maliyet":250000},
           {"kod":"yardim","ad":"Kızılay ile yardım kampanyası başlat","aciklama":"Afetzedelere ayni ve nakdi yardım","memnuniyet":0.4,"gelisim":0,"maliyet":100000}]', 50, true),
('miting', 'Miting güvenlik planı', 'İlinde bir miting düzenlenecek. Miting başlamadan güvenlik ve trafik planını onayla.', 36, 30, '[]', 60, true),
('secim', 'Seçim güvenliği ve sandık düzeni', 'İlinde oy verme günü. Oy kullanma bitmeden sandık güvenliği ve seçim düzeni planını onayla.', 24, 30, '[]', 70, true),
('cimer', 'CİMER başvurusunu yanıtla', 'Valiliğine gelen CİMER başvurusunu 72 saat içinde CİMER ekranından yanıtla; yanıtlayınca görev kendiliğinden tamamlanır.', 72, 0, '[]', 80, false),
('toren', 'Resmî tören', 'Bugün milli/resmî gün. Valilik olarak resmî töreni düzenle ve tören konuşmanı yap.', 24, 40, '[]', 90, true),
('halk', 'Halk günü (kapı açık günü)', 'İlinde halk memnuniyeti düşük. 48 saat içinde valilikte halk günü düzenleyip vatandaşları dinle.', 48, 40, '[]', 95, true)
on conflict (kod) do update set ad = excluded.ad, aciklama = excluded.aciklama, sure_saat = excluded.sure_saat, rapor_min = excluded.rapor_min,
  secenekler = excluded.secenekler, sira = excluded.sira, elle = excluded.elle;

insert into oyun.kidem_kaynak(kod, ad, puan, gunluk_tavan, sira) values
  ('vali_gorev', 'Valilik görevi', 1, 2, 200), ('vali_kurul', 'İl Koordinasyon Kurulu''na katılım', 0.5, 0.5, 201)
on conflict (kod) do nothing;

-- Yardımcılar
create or replace function oyun.vali_karne(p_atama bigint) returns jsonb language sql stable set search_path = '' as $$
  select jsonb_build_object('tamam', count(*) filter (where durum = 'tamam'), 'kacirildi', count(*) filter (where durum = 'kacirildi'),
    'acik', (select count(*) from oyun.vali_gorev g2 where g2.atama_id = p_atama and g2.durum = 'acik'),
    'puan', case when count(*) filter (where durum in ('tamam','kacirildi')) = 0 then null
                 else round(100.0 * count(*) filter (where durum = 'tamam') / count(*) filter (where durum in ('tamam','kacirildi'))) end)
  from oyun.vali_gorev where atama_id = p_atama and olusturma > oyun.simdi() - interval '30 days'
$$;
create or replace function oyun.vali_kurul_uyeleri(p_il smallint) returns table(user_id uuid, rol text) language sql stable set search_path = '' as $$
  select distinct on (x.user_id) x.user_id, x.rol from (
    select m.user_id, 'Belediye Başkanı'::text rol, 1 s from oyun.makamlar m where m.tur = 'bel' and m.il_id = p_il and m.bit is null
    union all select m.user_id, 'Milletvekili', 2 from oyun.makamlar m where m.tur = 'mv' and m.il_id = p_il and m.bit is null
    union all select o.baskan, 'Ticaret Odası Başkanı', 3 from oyun.oda o where o.il_id = p_il and o.baskan is not null
    union all select b.user_id, coalesce(pa.kisa || ' ', '') || 'İl Başkanı', 4 from oyun.il_baskanlik b
      join oyun.partiler pa on pa.id = b.parti_id and not pa.kapali where b.il_id = p_il and b.aktif and b.bitis is null
  ) x where x.user_id is not null order by x.user_id, x.s
$$;
create or replace function oyun.vali_etki(p_il smallint, p_mem numeric, p_gel numeric) returns void language sql set search_path = '' as $$
  update oyun.il_durum set memnuniyet = least(100, greatest(0, memnuniyet + coalesce(p_mem, 0))),
                           gelisim = least(100, greatest(0, gelisim + coalesce(p_gel, 0))) where il_id = p_il
$$;
revoke all on function oyun.vali_karne(bigint), oyun.vali_kurul_uyeleri(smallint), oyun.vali_etki(smallint, numeric, numeric) from public, anon, authenticated;

-- Görev üretici + süre denetimi + kurul kapanışı + Ayın Valisi (5 dakikada bir)
create or replace function oyun.vali_gorev_tick() returns integer
language plpgsql security definer set search_path = '' as $$
declare t timestamptz := oyun.simdi(); yerel timestamp := oyun.simdi() at time zone 'Europe/Istanbul';
  hafta bigint; hafta_son timestamptz; gun_son timestamptz; n int := 0; k int; r record; x record; onceki date; uyeler int;
begin
  if not pg_try_advisory_xact_lock(hashtext('oyun.vali_gorev_tick')) then return 0; end if;
  hafta := to_char(yerel, 'IYYYIW')::bigint;
  hafta_son := (date_trunc('week', yerel) + interval '7 days') at time zone 'Europe/Istanbul';
  gun_son := (date_trunc('day', yerel) + interval '1 day') at time zone 'Europe/Istanbul';

  -- görevden ayrılan valinin açık görevleri düşer
  update oyun.vali_gorev g set durum = 'iptal' where g.durum = 'acik'
     and not exists (select 1 from oyun.icisleri_atama a where a.id = g.atama_id and a.durum = 'aktif' and (a.bitis is null or a.bitis > t));

  -- haftalık rutin görevler (haftanın bitmesine 24 saatten az kaldıysa yeni vali o hafta için görev almaz)
  if hafta_son - t > interval '24 hours' then
    insert into oyun.vali_gorev(il_id, vali, atama_id, kod, kaynak, kaynak_id, baslik, aciklama, olusturma, son)
    select a.il_id, a.hedef, a.id, gt.kod, 'hafta', hafta, gt.ad, gt.aciklama, t, hafta_son
      from oyun.icisleri_atama a cross join oyun.vali_gorev_tur gt
     where a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > t) and gt.kod in ('kurul','asayis_rapor','denetim')
    on conflict do nothing;
    get diagnostics k = row_count; n := n + k;
  end if;

  -- resmî tören (milli günler)
  if to_char(yerel, 'MM-DD') in ('03-18','04-23','05-19','07-15','08-30','10-29','11-10') then
    insert into oyun.vali_gorev(il_id, vali, atama_id, kod, kaynak, kaynak_id, baslik, aciklama, olusturma, son)
    select a.il_id, a.hedef, a.id, 'toren', 'gun', to_char(yerel, 'YYYYMMDD')::bigint,
           'Resmî tören · ' || case to_char(yerel, 'MM-DD') when '03-18' then '18 Mart Çanakkale Zaferi' when '04-23' then '23 Nisan Ulusal Egemenlik ve Çocuk Bayramı'
             when '05-19' then '19 Mayıs Atatürk''ü Anma, Gençlik ve Spor Bayramı' when '07-15' then '15 Temmuz Demokrasi ve Millî Birlik Günü'
             when '08-30' then '30 Ağustos Zafer Bayramı' when '10-29' then '29 Ekim Cumhuriyet Bayramı' else '10 Kasım Atatürk''ü Anma Günü' end,
           (select aciklama from oyun.vali_gorev_tur where kod = 'toren'), t, gun_son
      from oyun.icisleri_atama a where a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > t) and gun_son - t > interval '2 hours'
    on conflict do nothing;
    get diagnostics k = row_count; n := n + k;
  end if;

  -- halk günü: memnuniyet %40'ın altında, 3 günde bir
  insert into oyun.vali_gorev(il_id, vali, atama_id, kod, kaynak, kaynak_id, baslik, aciklama, olusturma, son)
  select a.il_id, a.hedef, a.id, 'halk', 'donem', floor(extract(epoch from t) / 259200)::bigint,
         format('Halk günü · memnuniyet %%%s', round(d.memnuniyet)), (select aciklama from oyun.vali_gorev_tur where kod = 'halk'), t, t + interval '48 hours'
    from oyun.icisleri_atama a join oyun.il_durum d on d.il_id = a.il_id
   where a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > t) and d.memnuniyet < 40
  on conflict do nothing;
  get diagnostics k = row_count; n := n + k;

  -- halk eylemleri ve sendika eylemleri
  insert into oyun.vali_gorev(il_id, vali, atama_id, kod, kaynak, kaynak_id, baslik, aciklama, olusturma, son)
  select a.il_id, a.hedef, a.id, 'eylem', 'sokak', e.id, format('Halk eylemi #%s · kamu düzeni', e.id),
         (select aciklama from oyun.vali_gorev_tur where kod = 'eylem'), t, least(t + interval '6 hours', greatest(e.bitis, t + interval '1 hour'))
    from oyun.sokak_eylem e join oyun.icisleri_atama a on a.il_id = e.il_id and a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > t)
   where e.durum = 'aktif' and e.bitis > t
  on conflict do nothing;
  get diagnostics k = row_count; n := n + k;
  insert into oyun.vali_gorev(il_id, vali, atama_id, kod, kaynak, kaynak_id, baslik, aciklama, olusturma, son)
  select a.il_id, a.hedef, a.id, 'eylem', 'sendika', e.id,
         format('Sendika eylemi · %s', left(coalesce(e.baslik, e.tur), 80)),
         (select aciklama from oyun.vali_gorev_tur where kod = 'eylem'), t, least(t + interval '6 hours', greatest(e.bit, t + interval '1 hour'))
    from oyun.isen_eylem e join oyun.icisleri_atama a on a.il_id = e.il_id and a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > t)
   where e.durum = 'aktif' and e.bit > t and e.il_id is not null
  on conflict do nothing;
  get diagnostics k = row_count; n := n + k;

  -- afet
  insert into oyun.vali_gorev(il_id, vali, atama_id, kod, kaynak, kaynak_id, baslik, aciklama, olusturma, son)
  select a.il_id, a.hedef, a.id, 'afet', 'afet', f.id, format('Afet · %s', left(coalesce(f.olay, 'acil durum'), 80)),
         (select aciklama from oyun.vali_gorev_tur where kod = 'afet'), t, greatest(f.olusturma + interval '12 hours', t + interval '2 hours')
    from oyun.sigorta_sehir_afetleri f join oyun.icisleri_atama a on a.il_id = f.il_id and a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > t)
   where f.olusturma > t - interval '12 hours'
  on conflict do nothing;
  get diagnostics k = row_count; n := n + k;

  -- ildeki miting (36 saat içinde başlayacak)
  insert into oyun.vali_gorev(il_id, vali, atama_id, kod, kaynak, kaynak_id, baslik, aciklama, olusturma, son)
  select a.il_id, a.hedef, a.id, 'miting', 'miting', mt.id, format('Miting güvenlik planı · %s', left(coalesce(mt.baslik, 'miting'), 80)),
         (select aciklama from oyun.vali_gorev_tur where kod = 'miting'), t, mt.bas
    from oyun.mitingler mt join oyun.icisleri_atama a on a.il_id = mt.il_id and a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > t)
   where mt.bas > t + interval '20 minutes' and mt.bas <= t + interval '36 hours'
  on conflict do nothing;
  get diagnostics k = row_count; n := n + k;

  -- oy verme günü
  insert into oyun.vali_gorev(il_id, vali, atama_id, kod, kaynak, kaynak_id, baslik, aciklama, olusturma, son)
  select a.il_id, a.hedef, a.id, 'secim', 'secim', s.id,
         'Seçim güvenliği · ' || case s.tur when 'cb' then 'Cumhurbaşkanlığı seçimi' when 'cb2' then 'Cumhurbaşkanlığı 2. tur' when 'mv' then 'Milletvekili genel seçimi'
           when 'bel' then 'Belediye seçimi' else 'Milletvekili ara seçimi' end,
         (select aciklama from oyun.vali_gorev_tur where kod = 'secim'), t, s.oy_bit
    from oyun.secimler s join oyun.icisleri_atama a on a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > t)
   where s.tur in ('cb','cb2','mv','bel','mv_ara') and coalesce(s.durum, '') not in ('iptal','bitti','tamam')
     and s.oy_bas is not null and s.oy_bit is not null and s.oy_bas <= t + interval '24 hours' and s.oy_bit > t + interval '30 minutes'
     and (s.tur <> 'mv_ara' or s.hedef_il_id is null or s.hedef_il_id = a.il_id)
  on conflict do nothing;
  get diagnostics k = row_count; n := n + k;

  -- CİMER valilik başvuruları
  insert into oyun.vali_gorev(il_id, vali, atama_id, kod, kaynak, kaynak_id, baslik, aciklama, olusturma, son)
  select a.il_id, a.hedef, a.id, 'cimer', 'cimer', c.id, format('CİMER · %s', left(c.konu, 80)),
         (select aciklama from oyun.vali_gorev_tur where kod = 'cimer'), t, greatest(c.zaman, a.bas) + interval '72 hours'
    from oyun.cimer_basvuru c join oyun.icisleri_atama a on a.il_id = c.il_id and a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > t)
   where c.hedef = 'valilik' and c.durum <> 'sonuclandi' and c.zaman > t - interval '7 days' and c.gonderen <> a.hedef
  on conflict do nothing;
  get diagnostics k = row_count; n := n + k;
  -- yanıtlanan CİMER görevi kendiliğinden tamamlanır
  for r in update oyun.vali_gorev g set durum = 'tamam', tamam_at = c.cevap_at
             from oyun.cimer_basvuru c
            where g.kod = 'cimer' and g.durum = 'acik' and c.id = g.kaynak_id and c.durum = 'sonuclandi' and c.cevaplayan = g.vali and c.cevap_at <= g.son
           returning g.vali loop
    perform oyun.kidem_ekle(r.vali, 'vali_gorev');
  end loop;
  -- kaynağı kalkan miting görevi düşer
  update oyun.vali_gorev g set durum = 'iptal' where g.durum = 'acik' and g.kod = 'miting'
     and not exists (select 1 from oyun.mitingler mt where mt.id = g.kaynak_id);

  -- İl Koordinasyon Kurulu kapanışı
  for x in select * from oyun.vali_kurul where durum = 'acik' and bit <= t order by id limit 50 for update skip locked loop
    select count(*) into uyeler from oyun.vali_kurul_uye where kurul_id = x.id and katildi is not null;
    update oyun.vali_kurul set durum = 'bitti', katilim = uyeler,
      sonuc = format('%s davetliden %s kişi katıldı.', (select count(*) from oyun.vali_kurul_uye where kurul_id = x.id), uyeler) where id = x.id;
    perform oyun.vali_etki(x.il_id, 0.2, least(0.8, 0.2 + 0.1 * uyeler));
    update oyun.vali_gorev set durum = 'tamam', tamam_at = t, rapor = format('Kurul #%s · %s', x.id, x.konu)
     where atama_id = x.atama_id and kod = 'kurul' and durum = 'acik';
    if found then perform oyun.kidem_ekle(x.vali, 'vali_gorev'); end if;
    perform oyun.gazete_ekle('duyuru', format('%s İl Koordinasyon Kurulu', (select ad from oyun.iller where id = x.il_id)),
      format('%s Valisi %s başkanlığında toplanan İl Koordinasyon Kurulu "%s" gündemiyle tamamlandı; %s üye katıldı.',
        (select ad from oyun.iller where id = x.il_id), oyun.kad(x.vali), x.konu, uyeler), x.id, t);
  end loop;

  -- süresi geçen görevler
  update oyun.vali_gorev set durum = 'kacirildi' where durum = 'acik' and son <= t;

  -- ihmal bildirimi (7 günde 3 kaçırma; günde en çok bir kez) — görevden alma yok
  for r in select g.atama_id, g.vali, g.il_id, count(*) adet from oyun.vali_gorev g
            where g.durum = 'kacirildi' and g.son > t - interval '7 days'
              and exists (select 1 from oyun.icisleri_atama a where a.id = g.atama_id and a.durum = 'aktif')
            group by g.atama_id, g.vali, g.il_id having count(*) >= 3 loop
    insert into oyun.vali_ihmal_bildirim(atama_id, gun) values (r.atama_id, yerel::date) on conflict do nothing;
    if found then
      perform oyun.bildir(m.user_id, format('Valilik karnesi: %s Valisi %s son 7 günde %s görevi zamanında yapmadı (karne %%%s). Devlet › Valilik › Valiler.',
          (select ad from oyun.iller where id = r.il_id), oyun.kad(r.vali), r.adet, coalesce((oyun.vali_karne(r.atama_id)->>'puan'), '—')), t)
        from oyun.makamlar m where m.bit is null and (m.tur = 'cb' or (m.tur = 'bakan' and m.bakanlik = 'icisleri'));
      perform oyun.bildir(r.vali, format('Valilik karnen düşüyor: son 7 günde %s görevi kaçırdın. Cumhurbaşkanı ve İçişleri Bakanı bilgilendirildi.', r.adet), t);
    end if;
  end loop;

  -- Ayın Valisi (ayın ilk 3 günü, önceki ay için bir kez)
  if extract(day from yerel) <= 3 then
    onceki := (date_trunc('month', yerel) - interval '1 month')::date;
    if not exists (select 1 from oyun.vali_odul where ay = onceki) then
      select g.vali, max(g.il_id) il_id, count(*) filter (where g.durum = 'tamam') tamam,
             round(100.0 * count(*) filter (where g.durum = 'tamam') / nullif(count(*) filter (where g.durum in ('tamam','kacirildi')), 0)) karne
        into r
        from oyun.vali_gorev g
       where (g.son at time zone 'Europe/Istanbul') >= onceki and (g.son at time zone 'Europe/Istanbul') < date_trunc('month', yerel)
       group by g.vali having count(*) filter (where g.durum = 'tamam') >= 5
       order by 4 desc nulls last, 3 desc limit 1;
      if r.vali is not null then
        insert into oyun.vali_odul(ay, user_id, il_id, karne, tamam, zaman) values (onceki, r.vali, r.il_id, r.karne, r.tamam, t) on conflict do nothing;
        perform oyun.kidem_ekle(r.vali, 3::numeric);
        perform oyun.bildir(r.vali, format('Tebrikler! %s ayının valisi seçildin (karne %%%s, %s görev). +3 kıdem.', to_char(onceki, 'MM.YYYY'), r.karne, r.tamam), t);
        perform oyun.gazete_ekle('duyuru', 'Ayın Valisi · ' || to_char(onceki, 'MM.YYYY'),
          format('%s, %s görevi zamanında tamamlayarak (karne %%%s) ayın valisi seçildi.', oyun.kad(r.vali), r.tamam, r.karne), null, t);
      end if;
    end if;
  end if;
  return n;
end $$;
revoke all on function oyun.vali_gorev_tick() from public, anon, authenticated;

insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif)
values ('vali_gorev', 'select oyun.vali_gorev_tick()', 5, 2, 82, true)
on conflict (adim) do update set komut = excluded.komut, periyot_dk = excluded.periyot_dk;

-- ---------------------------------------------------------------- oyuncu RPC'leri
create or replace function public.vali_masa() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); x oyun.icisleri_atama; d oyun.il_durum;
begin
  x := oyun.vali_atama(p.id);
  if x.id is null then raise exception 'Görevde olduğun bir valilik yok.'; end if;
  select * into d from oyun.il_durum where il_id = x.il_id;
  return jsonb_build_object('simdi', t, 'atama_id', x.id, 'il_id', x.il_id, 'il', (select ad from oyun.iller where id = x.il_id),
    'il_durum', jsonb_build_object('memnuniyet', round(coalesce(d.memnuniyet, 0), 1), 'gelisim', round(coalesce(d.gelisim, 0), 1)),
    'karne', oyun.vali_karne(x.id),
    'belediye_baskani', (select oyun.sm_kisi(m.user_id) from oyun.makamlar m where m.tur = 'bel' and m.il_id = x.il_id and m.bit is null limit 1),
    'milletvekilleri', (select coalesce(jsonb_agg(oyun.sm_kisi(m.user_id)), '[]'::jsonb) from oyun.makamlar m where m.tur = 'mv' and m.il_id = x.il_id and m.bit is null),
    'oda_baskani', (select oyun.sm_kisi(o.baskan) from oyun.oda o where o.il_id = x.il_id and o.baskan is not null),
    'aktif_eylem', (select count(*) from oyun.sokak_eylem e where e.il_id = x.il_id and e.durum = 'aktif' and e.bitis > t)
                  + (select count(*) from oyun.isen_eylem e where e.il_id = x.il_id and e.durum = 'aktif' and e.bit > t),
    'yakin_miting', (select coalesce(jsonb_agg(jsonb_build_object('id', mt.id, 'baslik', mt.baslik, 'bas', mt.bas, 'kim', oyun.kad(mt.user_id)) order by mt.bas), '[]'::jsonb)
                       from (select * from oyun.mitingler where il_id = x.il_id and bas > t and bas <= t + interval '48 hours' order by bas limit 10) mt),
    'cimer_bekleyen', (select count(*) from oyun.cimer_basvuru c where c.hedef = 'valilik' and c.il_id = x.il_id and c.durum <> 'sonuclandi'),
    'acik', (select coalesce(jsonb_agg(jsonb_build_object('id', g.id, 'kod', g.kod, 'baslik', g.baslik, 'aciklama', g.aciklama, 'son', g.son, 'olusturma', g.olusturma,
               'elle', gt.elle, 'rapor_min', gt.rapor_min, 'secenekler', gt.secenekler) order by g.son), '[]'::jsonb)
             from oyun.vali_gorev g join oyun.vali_gorev_tur gt on gt.kod = g.kod where g.atama_id = x.id and g.durum = 'acik'),
    'gecmis', (select coalesce(jsonb_agg(jsonb_build_object('id', g.id, 'kod', g.kod, 'baslik', g.baslik, 'durum', g.durum, 'son', g.son, 'tamam_at', g.tamam_at,
               'secim', g.secim) order by g.id desc), '[]'::jsonb)
             from (select * from oyun.vali_gorev where atama_id = x.id and durum in ('tamam','kacirildi') order by id desc limit 20) g),
    'kurul', (select jsonb_build_object('id', k.id, 'konu', k.konu, 'gundem', k.gundem, 'bas', k.bas, 'bit', k.bit, 'durum', k.durum, 'katilim', k.katilim, 'sonuc', k.sonuc,
               'uyeler', (select coalesce(jsonb_agg(jsonb_build_object('kad', oyun.kad(u.user_id), 'rol', u.rol, 'katildi', u.katildi, 'gorus', u.gorus) order by u.katildi nulls last), '[]'::jsonb)
                            from oyun.vali_kurul_uye u where u.kurul_id = k.id))
             from oyun.vali_kurul k where k.il_id = x.il_id order by k.id desc limit 1),
    'kurul_sonraki', (select max(k.bas) + interval '3 days' from oyun.vali_kurul k where k.il_id = x.il_id),
    'kurul_davetli', (select count(*) from oyun.vali_kurul_uyeleri(x.il_id) w where w.user_id <> p.id),
    'son_emir', x.son_karar);
end $$;

create or replace function public.vali_gorev_tamamla(p_gorev bigint, p_secim text, p_rapor text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); g oyun.vali_gorev; gt oyun.vali_gorev_tur; s jsonb; rp text;
  ilad text; maliyet numeric := 0; mem numeric := 0; gel numeric := 0; secad text; kid numeric;
begin
  if p.yasakli then raise exception 'Hesabın kısıtlı.'; end if;
  select * into g from oyun.vali_gorev where id = p_gorev for update;
  if g.id is null or g.vali <> p.id then raise exception 'Görev bulunamadı.'; end if;
  if (oyun.vali_atama(p.id)).id is distinct from g.atama_id then raise exception 'Bu görev artık senin valiliğine ait değil.'; end if;
  if g.durum <> 'acik' then raise exception 'Bu görev zaten kapandı.'; end if;
  if g.son <= t then raise exception 'Görevin süresi doldu.'; end if;
  select * into gt from oyun.vali_gorev_tur where kod = g.kod;
  if not gt.elle then
    raise exception '%', case g.kod when 'kurul' then 'Bu görev İl Koordinasyon Kurulu toplanıp tamamlanınca kendiliğinden kapanır.'
                                    else 'Bu görev başvuru CİMER ekranından yanıtlanınca kendiliğinden kapanır.' end;
  end if;
  if jsonb_array_length(gt.secenekler) > 0 then
    select e into s from jsonb_array_elements(gt.secenekler) e where e->>'kod' = p_secim;
    if s is null then raise exception 'Bir karar seç.'; end if;
    maliyet := coalesce((s->>'maliyet')::numeric, 0); mem := coalesce((s->>'memnuniyet')::numeric, 0); gel := coalesce((s->>'gelisim')::numeric, 0);
    secad := s->>'ad';
  end if;
  rp := btrim(coalesce(p_rapor, ''));
  if char_length(rp) < gt.rapor_min then raise exception 'Rapor/açıklama en az % karakter olmalı.', gt.rapor_min; end if;
  if char_length(rp) > 0 then rp := oyun.metin_temizle(rp, 2000); end if;
  if oyun.kufurlu(coalesce(rp, '')) then raise exception 'Metinde uygunsuz bir ifade var.'; end if;
  select ad into ilad from oyun.iller where id = g.il_id;
  if maliyet > 0 then
    perform oyun.bm_kasa_harca('icisleri', maliyet / oyun.pazar_tl_milyar(), 'gider', format('%s Valiliği · %s (görev #%s)', ilad, secad, g.id));
  end if;
  case g.kod
    when 'toren' then mem := 0.3;
    when 'halk' then mem := 0.4;
    when 'secim' then mem := 0.1;
    when 'miting' then null;
    else null;
  end case;
  if mem <> 0 or gel <> 0 then perform oyun.vali_etki(g.il_id, mem, gel); end if;
  update oyun.vali_gorev set durum = 'tamam', tamam_at = t, secim = p_secim, rapor = nullif(rp, '') where id = g.id;
  kid := oyun.kidem_ekle(p.id, 'vali_gorev');

  -- göreve göre yan etkiler
  if g.kod = 'asayis_rapor' then
    perform oyun.bildir(m.user_id, format('%s Valisi %s haftalık asayiş raporunu gönderdi. Devlet › Valilik › Valiler.', ilad, p.kad), t)
      from oyun.makamlar m where m.bit is null and (m.tur = 'cb' or (m.tur = 'bakan' and m.bakanlik = 'icisleri')) and m.user_id <> p.id;
  elsif g.kod = 'denetim' then
    perform oyun.gazete_ekle('duyuru', format('%s Valiliği denetim raporu', ilad), format('%s: %s', secad, left(rp, 600)), g.id, t);
    if p_secim = 'belediye' then
      perform oyun.bildir(m.user_id, format('%s Valiliği belediye hizmetlerini denetledi. Rapor: %s', ilad, left(rp, 300)), t)
        from oyun.makamlar m where m.tur = 'bel' and m.il_id = g.il_id and m.bit is null;
    end if;
  elsif g.kod = 'eylem' then
    perform oyun.gazete_ekle('duyuru', format('%s Valiliği açıklaması', ilad), format('%s · %s', secad, left(rp, 600)), g.id, t);
    if g.kaynak = 'sokak' then
      begin perform oyun.sokak_duyur(g.kaynak_id, format('%s Valiliği: %s — %s', ilad, secad, left(rp, 300))); exception when others then null; end;
    end if;
  elsif g.kod = 'afet' then
    perform oyun.gazete_ekle('duyuru', format('%s Valiliği afet açıklaması', ilad), format('%s · %s', secad, left(rp, 600)), g.id, t);
  elsif g.kod = 'miting' then
    perform oyun.bildir(mt.user_id, format('%s Valiliği "%s" mitingin için güvenlik ve trafik planını onayladı.', ilad, left(coalesce(mt.baslik, 'miting'), 80)), t)
      from oyun.mitingler mt where mt.id = g.kaynak_id and mt.user_id <> p.id;
  elsif g.kod in ('toren', 'secim', 'halk') then
    perform oyun.olay('makam', format('%s Valisi %s: %s.', ilad, p.kad, g.baslik), g.il_id, null, t);
  end if;
  return public.vali_masa() || jsonb_build_object('tamamlanan', g.baslik, 'kidem', kid);
end $$;

create or replace function public.vali_kurul_ac(p_konu text, p_gundem text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); x oyun.icisleri_atama; k text; gd text; v_id bigint; ilad text; davet int;
begin
  if p.yasakli then raise exception 'Hesabın kısıtlı.'; end if;
  x := oyun.vali_atama(p.id);
  if x.id is null then raise exception 'İl Koordinasyon Kurulu''nu yalnız ilin valisi toplar.'; end if;
  k := btrim(coalesce(p_konu, '')); gd := btrim(coalesce(p_gundem, ''));
  if char_length(k) not between 5 and 120 then raise exception 'Kurul konusu 5–120 karakter olmalı.'; end if;
  if char_length(gd) not between 30 and 1500 then raise exception 'Gündem 30–1500 karakter olmalı.'; end if;
  if oyun.kufurlu(k || ' ' || gd) then raise exception 'Metinde uygunsuz bir ifade var.'; end if;
  k := oyun.metin_temizle(k, 120); gd := oyun.metin_temizle(gd, 1500);
  perform pg_advisory_xact_lock(77119, x.il_id);
  if exists (select 1 from oyun.vali_kurul where il_id = x.il_id and durum = 'acik') then raise exception 'İlinde zaten toplantı hâlinde bir kurul var.'; end if;
  if exists (select 1 from oyun.vali_kurul where il_id = x.il_id and bas > t - interval '3 days') then
    raise exception 'İl Koordinasyon Kurulu 3 günde bir toplanabilir.'; end if;
  select ad into ilad from oyun.iller where id = x.il_id;
  insert into oyun.vali_kurul(il_id, vali, atama_id, konu, gundem, bas, bit) values (x.il_id, p.id, x.id, k, gd, t, t + interval '2 hours') returning vali_kurul.id into v_id;
  insert into oyun.vali_kurul_uye(kurul_id, user_id, rol) select v_id, w.user_id, w.rol from oyun.vali_kurul_uyeleri(x.il_id) w where w.user_id <> p.id
    on conflict do nothing;
  get diagnostics davet = row_count;
  perform oyun.bildir(u.user_id, format('%s Valisi %s İl Koordinasyon Kurulu''nu topladı: "%s". 2 saat içinde katılıp görüşünü yazabilirsin (Devlet › Valilik › Kurul).', ilad, p.kad, k), t)
    from oyun.vali_kurul_uye u where u.kurul_id = v_id;
  perform oyun.olay('makam', format('%s Valisi %s, İl Koordinasyon Kurulu''nu "%s" gündemiyle topladı.', ilad, p.kad, k), x.il_id, null, t);
  return public.vali_masa() || jsonb_build_object('davet', davet);
end $$;

create or replace function public.vali_kurul_davetlerim() returns jsonb
language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', k.id, 'il', i.ad, 'vali', oyun.kad(k.vali), 'konu', k.konu, 'gundem', k.gundem, 'bas', k.bas, 'bit', k.bit,
           'rol', u.rol, 'katildi', u.katildi, 'gorus', u.gorus,
           'katilan', (select count(*) from oyun.vali_kurul_uye z where z.kurul_id = k.id and z.katildi is not null),
           'davetli', (select count(*) from oyun.vali_kurul_uye z where z.kurul_id = k.id)) order by k.bit), '[]'::jsonb)
    from oyun.vali_kurul_uye u join oyun.vali_kurul k on k.id = u.kurul_id join oyun.iller i on i.id = k.il_id
   where u.user_id = (oyun.profilim()).id and k.durum = 'acik' and k.bit > oyun.simdi()
$$;

create or replace function public.vali_kurul_katil(p_kurul bigint, p_gorus text) returns jsonb
language plpgsql security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); k oyun.vali_kurul; g text;
begin
  select * into k from oyun.vali_kurul where id = p_kurul;
  if k.id is null or k.durum <> 'acik' or k.bit <= t then raise exception 'Kurul toplantısı sona erdi.'; end if;
  if not exists (select 1 from oyun.vali_kurul_uye where kurul_id = k.id and user_id = p.id) then raise exception 'Bu kurula davetli değilsin.'; end if;
  g := btrim(coalesce(p_gorus, ''));
  if char_length(g) > 600 then raise exception 'Görüş en çok 600 karakter olabilir.'; end if;
  if g <> '' then
    if oyun.kufurlu(g) then raise exception 'Metinde uygunsuz bir ifade var.'; end if;
    g := oyun.metin_temizle(g, 600);
  end if;
  update oyun.vali_kurul_uye set katildi = coalesce(katildi, t), gorus = coalesce(nullif(g, ''), gorus)
   where kurul_id = k.id and user_id = p.id;
  perform oyun.kidem_ekle(p.id, 'vali_kurul');
  return public.vali_kurul_davetlerim();
end $$;

create or replace function public.vali_karneler() returns jsonb
language plpgsql stable security definer set search_path = '' as $$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); yetkili boolean;
begin
  yetkili := oyun.vali_atama_yetkili(p.id) is not null or coalesce(p.yonetici, false);
  return jsonb_build_object(
    'valiler', (select coalesce(jsonb_agg(jsonb_build_object('il_id', a.il_id, 'il', i.ad, 'vali', oyun.kad(a.hedef), 'karne', oyun.vali_karne(a.id),
        'son_rapor', case when yetkili then (select jsonb_build_object('zaman', g.tamam_at, 'metin', g.rapor) from oyun.vali_gorev g
                                              where g.atama_id = a.id and g.kod = 'asayis_rapor' and g.durum = 'tamam' order by g.id desc limit 1) end)
        order by i.ad), '[]'::jsonb)
      from oyun.icisleri_atama a join oyun.iller i on i.id = a.il_id where a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > t)),
    'ayin_valisi', (select coalesce(jsonb_agg(jsonb_build_object('ay', o.ay, 'vali', oyun.kad(o.user_id), 'il', (select ad from oyun.iller where id = o.il_id),
        'karne', o.karne, 'tamam', o.tamam) order by o.ay desc), '[]'::jsonb) from (select * from oyun.vali_odul order by ay desc limit 6) o),
    'yetkili', yetkili);
end $$;

revoke all on function public.vali_masa(), public.vali_gorev_tamamla(bigint, text, text), public.vali_kurul_ac(text, text),
  public.vali_kurul_davetlerim(), public.vali_kurul_katil(bigint, text), public.vali_karneler() from public, anon;
grant execute on function public.vali_masa(), public.vali_gorev_tamamla(bigint, text, text), public.vali_kurul_ac(text, text),
  public.vali_kurul_davetlerim(), public.vali_kurul_katil(bigint, text), public.vali_karneler() to authenticated;

-- ---------------------------------------------------------------- 6) İL EMİRLERİ GENİŞLER
do $e$
declare r record;
begin
  for r in select conname from pg_constraint where conrelid = 'oyun.icisleri_il_emir'::regclass and contype = 'c'
              and pg_get_constraintdef(oid) like '%devriye%' and pg_get_constraintdef(oid) not like '%afet_hazirlik%' loop
    execute format('alter table oyun.icisleri_il_emir drop constraint %I', r.conname);
  end loop;
  if not exists (select 1 from pg_constraint where conrelid = 'oyun.icisleri_il_emir'::regclass and conname = 'icisleri_il_emir_tur_v2') then
    alter table oyun.icisleri_il_emir add constraint icisleri_il_emir_tur_v2
      check (tur in ('devriye','takviye','uzlasma','afet_hazirlik','trafik','piyasa','kis'));
  end if;
end $e$;

create or replace function public.icisleri_il_emir_ver(p_atama bigint, p_tur text, p_gerekce text)
 returns jsonb language plpgsql security definer set search_path to '' as $function$
DECLARE u uuid:=auth.uid(); x oyun.icisleri_atama; t timestamptz:=oyun.simdi(); maliyet numeric; n bigint; ad text;
BEGIN
 IF u IS NULL OR p_tur NOT IN ('devriye','takviye','uzlasma','afet_hazirlik','trafik','piyasa','kis')
    OR char_length(btrim(coalesce(p_gerekce,''))) NOT BETWEEN 25 AND 1500 THEN RAISE EXCEPTION 'Geçerli emir ve en az 25 karakter gerekçe gerekli'; END IF;
 PERFORM pg_advisory_xact_lock(77118,1);
 SELECT * INTO x FROM oyun.icisleri_atama WHERE id=p_atama FOR UPDATE;
 IF x.id IS NULL OR x.durum<>'aktif' OR x.bitis<=t OR (x.hedef<>u AND oyun.bm_yetki(u,'icisleri') IS NULL) THEN RAISE EXCEPTION 'Aktif il görevi veya İçişleri yetkisi gerekli'; END IF;
 IF x.son_karar IS NOT NULL AND x.son_karar>t-interval '6 hours' THEN RAISE EXCEPTION 'Bu il makamında iki emir arasında 6 saat gerekir'; END IF;
 maliyet:=CASE p_tur WHEN 'devriye' THEN 150000 WHEN 'takviye' THEN 500000 WHEN 'uzlasma' THEN 100000
   WHEN 'afet_hazirlik' THEN 200000 WHEN 'trafik' THEN 120000 WHEN 'piyasa' THEN 150000 ELSE 180000 END;
 ad:=CASE p_tur WHEN 'devriye' THEN 'devriye ve asayiş' WHEN 'takviye' THEN 'takviye güvenlik' WHEN 'uzlasma' THEN 'uzlaşma masası'
   WHEN 'afet_hazirlik' THEN 'afet tatbikatı ve hazırlık' WHEN 'trafik' THEN 'trafik denetimi' WHEN 'piyasa' THEN 'fiyat ve piyasa denetimi' ELSE 'kış tedbirleri' END;
 PERFORM oyun.bm_kasa_harca('icisleri',maliyet/oyun.pazar_tl_milyar(),'gider','İl güvenlik ve uzlaşma emri #'||x.id);
 IF p_tur='devriye' THEN PERFORM oyun.vali_etki(x.il_id, 0.3, 0.2);
 ELSIF p_tur='takviye' THEN PERFORM oyun.vali_etki(x.il_id, -0.5, 0.6);
 ELSIF p_tur='uzlasma' THEN PERFORM oyun.vali_etki(x.il_id, 0.8, 0);
 ELSIF p_tur='afet_hazirlik' THEN PERFORM oyun.vali_etki(x.il_id, 0.1, 0.4);
 ELSIF p_tur='trafik' THEN PERFORM oyun.vali_etki(x.il_id, 0.2, 0.2);
 ELSIF p_tur='piyasa' THEN PERFORM oyun.vali_etki(x.il_id, 0.5, 0);
 ELSE PERFORM oyun.vali_etki(x.il_id, 0.3, 0.2);
 END IF;
 INSERT INTO oyun.icisleri_il_emir(atama_id,il_id,yapan,tur,gerekce,maliyet,tarih) VALUES(x.id,x.il_id,u,p_tur,btrim(p_gerekce),maliyet,t) RETURNING id INTO n;
 UPDATE oyun.icisleri_atama SET son_karar=t WHERE id=x.id;
 PERFORM oyun.gazete_ekle('duyuru','İl emri #'||n,(SELECT ad FROM oyun.iller WHERE id=x.il_id)||' Valiliği '||ad||' kararı: '||btrim(p_gerekce),n,t);
 RETURN jsonb_build_object('tamam',true,'id',n,'maliyet',maliyet);
END $function$;

select oyun.unvan_yenile();
