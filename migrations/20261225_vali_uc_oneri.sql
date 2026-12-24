-- 25.12.2026 (Destek #3547, #3551; Ercan onayı): valiye üç yeni yetki.
-- 1) Okul tatili  2) Halk bildirimleri  3) Belediye hizmet ihalelerini görme ve rapor yazma (yalnız izleme; işleme müdahale yok)
create table if not exists oyun.vyt_tatil (
  id bigint generated always as identity primary key, il_id smallint not null references oyun.iller(id), atama_id bigint not null, vali uuid not null,
  neden text not null, gerekce text not null, gun date not null, dayanak text, zaman timestamptz not null, unique (il_id, gun));
create table if not exists oyun.vyt_halk_tur (
  kod text primary key, baslik text not null, metin text not null, aylar int[], secenekler jsonb not null, aktif boolean not null default true);
create table if not exists oyun.vyt_halk (
  id bigint generated always as identity primary key, il_id smallint not null references oyun.iller(id), kod text not null references oyun.vyt_halk_tur(kod),
  olusturma timestamptz not null, son timestamptz not null, durum text not null default 'acik' check (durum in ('acik','cozuldu','kacti')),
  secim text, cozen uuid, kapandi timestamptz);
create unique index if not exists vyt_halk_acik on oyun.vyt_halk(il_id) where durum = 'acik';
create index if not exists vyt_halk_il on oyun.vyt_halk(il_id, id desc);
create table if not exists oyun.vyt_ihale_rapor (
  ihale_id bigint primary key, il_id smallint not null, vali uuid not null, sonuc text not null check (sonuc in ('uygun','eksik','supheli')),
  metin text not null, zaman timestamptz not null);
create index if not exists belediye_is_ihale_il_zaman on oyun.belediye_is_ihale(il_id, olusturma desc);
alter table oyun.vyt_tatil enable row level security; alter table oyun.vyt_halk_tur enable row level security;
alter table oyun.vyt_halk enable row level security; alter table oyun.vyt_ihale_rapor enable row level security;
revoke all on oyun.vyt_tatil, oyun.vyt_halk_tur, oyun.vyt_halk, oyun.vyt_ihale_rapor from public, anon, authenticated;

insert into oyun.vyt_halk_tur(kod, baslik, metin, aylar, secenekler) values
('koy_yolu','Köy yolu kapandı','Muhtarlar arıyor: köy yolundaki çukurlar yüzünden servisler geçemiyor.',null,'[{"kod":"ekip","ad":"İl Özel İdaresi ekibini gönder","maliyet":0.02,"mem":0.5,"gel":0.1},{"kod":"gecici","ad":"Geçici onarım yaptır","maliyet":0.008,"mem":0.25,"gel":0},{"kod":"incele","ad":"Yerinde incele, takvim açıkla","maliyet":0,"mem":0.1,"gel":0}]'),
('su','Köylerde içme suyu kesik','Birkaç köyde iki gündür su akmıyor. Halk tanker bekliyor.',null,'[{"kod":"boru","ad":"Arızalı hattı yenile","maliyet":0.025,"mem":0.5,"gel":0.1},{"kod":"tanker","ad":"Su tankeri gönder","maliyet":0.008,"mem":0.3,"gel":0},{"kod":"incele","ad":"Teknik ekiple yerinde incele","maliyet":0,"mem":0.1,"gel":0}]'),
('kar_yol','Kar yolları kapattı','Yüksek mahallelere ulaşılamıyor; hasta ve yaşlılar evde kaldı.',array[11,12,1,2,3],'[{"kod":"makine","ad":"Bütün kar makinelerini çıkar","maliyet":0.025,"mem":0.6,"gel":0},{"kod":"tuz","ad":"Ana yolları tuzla","maliyet":0.01,"mem":0.3,"gel":0},{"kod":"uyari","ad":"Halkı uyar, evde kalma çağrısı yap","maliyet":0,"mem":0.05,"gel":0}]'),
('isinma','Yakacak yardımı bekleyenler var','Dar gelirli aileler kışı yakacaksız geçirdiklerini anlatıyor.',array[11,12,1,2,3],'[{"kod":"yakacak","ad":"Yakacak dağıt","maliyet":0.02,"mem":0.6,"gel":0},{"kod":"vakif","ad":"Sosyal yardım vakfına yönlendir","maliyet":0.005,"mem":0.25,"gel":0},{"kod":"ziyaret","ad":"Aileleri ziyaret et","maliyet":0,"mem":0.15,"gel":0}]'),
('okul','Okulun çatısı akıyor','Veliler yağmurda sınıflara kova koyulduğunu söylüyor.',array[9,10,11,12,1,2,3,4,5,6],'[{"kod":"onar","ad":"Çatıyı onart","maliyet":0.02,"mem":0.4,"gel":0.2},{"kod":"tasi","ad":"Öğrencileri yakındaki okula taşı","maliyet":0.006,"mem":0.1,"gel":0},{"kod":"incele","ad":"Millî Eğitim Müdürüyle incele","maliyet":0,"mem":0.1,"gel":0}]'),
('fiyat','Pazarda fahiş fiyat şikâyeti','Vatandaş aynı ürünün etiketinin bir haftada ikiye katlandığını söylüyor.',null,'[{"kod":"denetim","ad":"Geniş denetim başlat","maliyet":0.01,"mem":0.45,"gel":0},{"kod":"esnaf","ad":"Esnaf odasıyla görüş","maliyet":0,"mem":0.2,"gel":0},{"kod":"uyari","ad":"Yazılı uyarı yayımla","maliyet":0,"mem":0.05,"gel":0}]'),
('saglik','Sağlık ocağında doktor yok','İlçede hastalar muayene için şehre gitmek zorunda kalıyor.',null,'[{"kod":"gezici","ad":"Gezici sağlık ekibi gönder","maliyet":0.018,"mem":0.5,"gel":0.1},{"kod":"gorevlendir","ad":"Geçici doktor görevlendir","maliyet":0.008,"mem":0.3,"gel":0},{"kod":"ilet","ad":"Sağlık Müdürlüğüne ilet","maliyet":0,"mem":0.05,"gel":0}]'),
('asayis','Mahallede hırsızlık arttı','Mahalleli gece devriyesi istiyor.',null,'[{"kod":"devriye","ad":"Gece devriyesini artır","maliyet":0.015,"mem":0.45,"gel":0},{"kod":"isik","ad":"Karanlık sokakları aydınlat","maliyet":0.012,"mem":0.35,"gel":0.1},{"kod":"toplanti","ad":"Mahalleliyle toplantı yap","maliyet":0,"mem":0.15,"gel":0}]'),
('kuraklik','Çiftçi sulama suyu istiyor','Tarlalar kuruyor; üreticiler ürünün yanacağını söylüyor.',array[5,6,7,8,9],'[{"kod":"kanal","ad":"Sulama kanalını temizlet","maliyet":0.022,"mem":0.5,"gel":0.2},{"kod":"tanker","ad":"Tankerle su taşı","maliyet":0.01,"mem":0.3,"gel":0},{"kod":"gorus","ad":"Üretici birliğiyle görüş","maliyet":0,"mem":0.1,"gel":0}]'),
('yangin','Ormanda duman görüldü','Köylüler ormanda duman gördüklerini bildirdi.',array[6,7,8,9],'[{"kod":"ekip","ad":"Orman ekiplerini hemen gönder","maliyet":0.02,"mem":0.6,"gel":0},{"kod":"yasak","ad":"Ormana girişi yasakla","maliyet":0,"mem":0.1,"gel":0},{"kod":"gozle","ad":"Gözetleme kulesinden izlet","maliyet":0,"mem":0,"gel":0}]'),
('kopek','Sokak hayvanları için iki ayrı şikâyet','Bir taraf güvenlik, diğer taraf bakım ve mama istiyor.',null,'[{"kod":"bakim","ad":"Bakım evini genişlet","maliyet":0.018,"mem":0.45,"gel":0},{"kod":"asi","ad":"Aşı ve kısırlaştırma başlat","maliyet":0.01,"mem":0.3,"gel":0},{"kod":"toplanti","ad":"Tarafları bir araya getir","maliyet":0,"mem":0.1,"gel":0}]'),
('elektrik','Uzun süren elektrik kesintisi','Esnafın dolaptaki ürünleri bozuluyor.',null,'[{"kod":"jenerator","ad":"Jeneratör gönder","maliyet":0.015,"mem":0.45,"gel":0},{"kod":"baski","ad":"Dağıtım şirketini makama çağır","maliyet":0,"mem":0.2,"gel":0},{"kod":"bilgi","ad":"Halkı bilgilendir","maliyet":0,"mem":0.05,"gel":0}]')
on conflict (kod) do update set baslik = excluded.baslik, metin = excluded.metin, aylar = excluded.aylar, secenekler = excluded.secenekler;

update oyun.vyt_ayar set p = '{"halk_ara_saat":20,"halk_sure_saat":48,"halk_ceza":0.3,"tatil_ara":7,"tatil_mem":0.2,"tatil_gel":0.3,"tatil_hakli_mem":1.0}'::jsonb || p;

create or replace function oyun.vyt_tatil_neden(p_kod text) returns text language sql immutable set search_path = '' as $f$
  select case p_kod when 'kar' then 'Yoğun kar yağışı' when 'don' then 'Buzlanma ve don' when 'sel' then 'Sel ve şiddetli yağış' when 'firtina' then 'Fırtına'
    when 'sicak' then 'Aşırı sıcak' when 'deprem' then 'Deprem sonrası güvenlik' when 'salgin' then 'Salgın hastalık' end $f$;

-- İlde son 72 saatte gerçek bir afet ya da belediye krizi yaşandıysa tatil "haklı" sayılır.
create or replace function oyun.vyt_tatil_dayanak(p_il smallint, t timestamptz) returns text language sql stable set search_path = '' as $f$
  select x.ad from (
    select a.olay ad, a.olusturma z from oyun.sigorta_sehir_afetleri a where a.il_id = p_il and a.olusturma > t - interval '72 hours'
    union all
    select c.baslik, k.baslangic from oyun.belediye_kriz k join oyun.belediye_kriz_katalog c on c.kod = k.kod
     where k.il_id = p_il and k.kod in ('kar','sel','deprem','sicak') and k.baslangic > t - interval '72 hours') x order by x.z desc limit 1 $f$;

create or replace function oyun.vyt_islem_ek(u uuid, p_islem text, v jsonb) returns jsonb language plpgsql set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); yarin date := (oyun.simdi() at time zone 'Europe/Istanbul')::date + 1; ay int := extract(month from yarin);
  x oyun.icisleri_atama := oyun.vali_yetki_atama(u); il smallint; ilad text; g text; kd text; ad text; dy text; n bigint;
  h oyun.vyt_halk; ht oyun.vyt_halk_tur; s jsonb; ih oyun.belediye_is_ihale; bas uuid;
begin
  if x.id is null then raise exception 'Bu yetki yalnız görevdeki valilerin ve valinin yetki verdiği vali yardımcılarınındır.'; end if;
  il := x.il_id; select i.ad into ilad from oyun.iller i where i.id = il;
  select m.user_id into bas from oyun.makamlar m where m.tur = 'bel' and m.il_id = il and m.bit is null limit 1;

  if p_islem = 'okul_tatil' then
    perform pg_advisory_xact_lock(927623, il::int);
    kd := v ->> 'neden'; ad := oyun.vyt_tatil_neden(kd); g := btrim(coalesce(v ->> 'gerekce', ''));
    if ad is null then raise exception 'Tatil nedenini seç.'; end if;
    if kd in ('kar','don') and ay not in (11,12,1,2,3) then raise exception 'Kar ve don nedeni yalnız kasım–mart arasında seçilebilir.'; end if;
    if kd = 'sicak' and ay not in (5,6,7,8,9) then raise exception 'Aşırı sıcak nedeni yalnız mayıs–eylül arasında seçilebilir.'; end if;
    if char_length(g) not between 20 and 400 or oyun.kufurlu(g) or oyun.bolucu(g) then raise exception 'Gerekçe 20 ile 400 karakter arasında ve uygun olmalı.'; end if;
    if extract(isodow from yarin) in (6,7) or to_char(yarin, 'MM-DD') in ('01-01','04-23','05-01','05-19','07-15','08-30','10-29') then
      raise exception 'Yarın okullar zaten kapalı.'; end if;
    if exists (select 1 from oyun.vyt_tatil k where k.il_id = il and k.gun > yarin - oyun.vyt_p('tatil_ara')::int) then
      raise exception 'Bir ilde % günde bir okul tatili ilan edilebilir.', oyun.vyt_p('tatil_ara'); end if;
    dy := oyun.vyt_tatil_dayanak(il, t);
    insert into oyun.vyt_tatil(il_id, atama_id, vali, neden, gerekce, gun, dayanak, zaman) values (il, x.id, u, kd, g, yarin, dy, t) returning id into n;
    if dy is not null then perform oyun.vali_etki(il, oyun.vyt_p('tatil_hakli_mem'), 0);
    else perform oyun.vali_etki(il, oyun.vyt_p('tatil_mem'), -oyun.vyt_p('tatil_gel')); end if;
    perform oyun.ajans_yayinla('vali:tatil:' || n, 'yerel', format('%s''de okullar yarın tatil', ilad),
      format('%s Valiliği %s tarihinde okulları bir gün tatil etti. Neden: %s. %s', ilad, to_char(yarin, 'DD.MM.YYYY'), lower(ad), left(g, 200)), '', 50, null, il, t);
    if bas is not null and bas <> u then perform oyun.bildir(bas, format('🏫 %s Valiliği yarın okulları tatil etti. Neden: %s.', ilad, lower(ad)), t); end if;
    return jsonb_build_object('tamam', true, 'id', n, 'gun', yarin, 'hakli', dy is not null);

  elsif p_islem = 'halk_coz' then
    if coalesce(v ->> 'bildirim', '') !~ '^\d{1,18}$' then raise exception 'Bildirim bulunamadı.'; end if;
    select * into h from oyun.vyt_halk where id = (v ->> 'bildirim')::bigint and il_id = il for update;
    if h.id is null then raise exception 'Bu bildirim senin iline ait değil.'; end if;
    if h.durum <> 'acik' or h.son <= t then raise exception 'Bu bildirim kapandı.'; end if;
    select * into ht from oyun.vyt_halk_tur where kod = h.kod;
    select o into s from jsonb_array_elements(ht.secenekler) o where o ->> 'kod' = v ->> 'secim';
    if s is null then raise exception 'Çözümü seç.'; end if;
    if (s ->> 'maliyet')::numeric > 0 then perform oyun.valilik_kasa_degis(il, -(s ->> 'maliyet')::numeric, 'gider', format('Halk bildirimi · %s · %s', ht.baslik, s ->> 'ad'), u); end if;
    update oyun.vyt_halk set durum = 'cozuldu', secim = s ->> 'kod', cozen = u, kapandi = t where id = h.id;
    perform oyun.vali_etki(il, (s ->> 'mem')::numeric, (s ->> 'gel')::numeric);
    perform oyun.ajans_yayinla('vali:halk:' || h.id, 'yerel', format('%s: %s', ilad, ht.baslik), format('%s Valiliğinin kararı: %s.', ilad, s ->> 'ad'), '', 25, null, il, t);
    return jsonb_build_object('tamam', true, 'mem', (s ->> 'mem')::numeric);

  elsif p_islem = 'ihale_rapor' then
    if coalesce(v ->> 'ihale', '') !~ '^\d{1,18}$' then raise exception 'İhale bulunamadı.'; end if;
    select * into ih from oyun.belediye_is_ihale where id = (v ->> 'ihale')::bigint and il_id = il;
    if ih.id is null then raise exception 'Bu ihale senin iline ait değil.'; end if;
    if ih.teklif_bit > t then raise exception 'Teklif süresi bitmeden rapor yazılamaz.'; end if;
    if ih.olusturma < t - interval '30 days' then raise exception 'Yalnız son 30 günün ihaleleri için rapor yazılabilir.'; end if;
    if ih.baskan = u then raise exception 'Kendi açtığın ihale için rapor yazamazsın.'; end if;
    kd := v ->> 'sonuc'; g := btrim(coalesce(v ->> 'metin', ''));
    if kd is null or kd not in ('uygun','eksik','supheli') then raise exception 'Raporun sonucunu seç.'; end if;
    if char_length(g) not between 40 and 800 or oyun.kufurlu(g) or oyun.bolucu(g) then raise exception 'Rapor 40 ile 800 karakter arasında ve uygun olmalı.'; end if;
    insert into oyun.vyt_ihale_rapor(ihale_id, il_id, vali, sonuc, metin, zaman) values (ih.id, il, u, kd, g, t) on conflict (ihale_id) do nothing;
    if not found then raise exception 'Bu ihale için zaten rapor yazıldı.'; end if;
    ad := case kd when 'uygun' then 'usule uygun' when 'eksik' then 'eksik bulundu' else 'incelenmesi istendi' end;
    perform oyun.ajans_yayinla('vali:ihale:' || ih.id, 'yerel', format('%s Valiliğinden ihale raporu: %s', ilad, ad), format('"%s" ihalesi hakkında valilik raporu: %s', left(ih.baslik, 90), left(g, 220)), g, 45, null, il, t);
    if ih.baskan is not null then perform oyun.bildir(ih.baskan, format('📋 %s Valiliği "%s" ihalen için rapor yayımladı (%s): %s', ilad, left(ih.baslik, 80), ad, left(g, 300)), t); end if;
    if kd = 'supheli' then perform oyun.valilik_karar_bildir_bakan(format('📋 %s Valiliği "%s" belediye ihalesinin incelenmesini istedi: %s', ilad, left(ih.baslik, 80), left(g, 300))); end if;
    return jsonb_build_object('tamam', true);
  end if;
  raise exception 'Geçersiz işlem.';
end $f$;

create or replace function oyun.vyt_ek_durum(p_il smallint, p_vali boolean, t timestamptz) returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object(
    'tatil', (select jsonb_build_object('gun', k.gun, 'neden', oyun.vyt_tatil_neden(k.neden), 'gerekce', k.gerekce) from oyun.vyt_tatil k
               where k.il_id = p_il and k.gun >= (t at time zone 'Europe/Istanbul')::date order by k.gun desc limit 1),
    'halk_son', (select coalesce(jsonb_agg(jsonb_build_object('baslik', ht.baslik, 'durum', h.durum, 'zaman', h.kapandi,
                   'karar', (select o ->> 'ad' from jsonb_array_elements(ht.secenekler) o where o ->> 'kod' = h.secim)) order by h.id desc), '[]'::jsonb)
                 from (select * from oyun.vyt_halk where il_id = p_il and durum <> 'acik' order by id desc limit 5) h join oyun.vyt_halk_tur ht on ht.kod = h.kod))
  || case when not p_vali then '{}'::jsonb else jsonb_build_object(
    'halk', (select jsonb_build_object('id', h.id, 'baslik', ht.baslik, 'metin', ht.metin, 'son', h.son, 'secenekler', ht.secenekler)
               from oyun.vyt_halk h join oyun.vyt_halk_tur ht on ht.kod = h.kod where h.il_id = p_il and h.durum = 'acik' and h.son > t limit 1),
    'tatil_izin', (select max(k.gun) + oyun.vyt_p('tatil_ara')::int - 1 from oyun.vyt_tatil k where k.il_id = p_il),
    'tatil_dayanak', oyun.vyt_tatil_dayanak(p_il, t),
    'ihaleler', (select coalesce(jsonb_agg(jsonb_build_object('id', i.id, 'baslik', i.baslik, 'butce', i.butce, 'durum', i.durum, 'olusturma', i.olusturma, 'teklif_bit', i.teklif_bit,
        'acik', i.teklif_bit > t, 'teklif', (select count(*) from oyun.belediye_is_teklif q where q.ihale_id = i.id),
        'en_dusuk', case when i.teklif_bit <= t then (select min(q.teklif) from oyun.belediye_is_teklif q where q.ihale_id = i.id) end,
        'kazanan', (select s.ad from oyun.sirketler s where s.id = i.kazanan_sirket), 'tutar', i.kazanan_teklif,
        'sahip', oyun.vyt_ad(oyun.sirket_sahibi(i.kazanan_sirket)),
        'baskan_ortak', exists (select 1 from oyun.sirket_ortaklari so where so.sirket_id = i.kazanan_sirket and so.user_id = i.baskan),
        'rapor', (select jsonb_build_object('sonuc', r.sonuc, 'metin', r.metin) from oyun.vyt_ihale_rapor r where r.ihale_id = i.id)) order by i.id desc), '[]'::jsonb)
      from (select * from oyun.belediye_is_ihale where il_id = p_il and olusturma > t - interval '30 days' order by id desc limit 10) i)) end $f$;

create or replace function oyun.vyt_halk_tick() returns jsonb language plpgsql set search_path = '' as $f$
declare t timestamptz := oyun.simdi(); saat int := extract(hour from oyun.simdi() at time zone 'Europe/Istanbul'); ay int := extract(month from oyun.simdi() at time zone 'Europe/Istanbul');
  r record; k oyun.vyt_halk_tur; n int := 0; m int := 0;
begin
  if not pg_try_advisory_xact_lock(927624) then return jsonb_build_object('kilitli', true); end if;
  for r in select h.id, h.il_id, ht.baslik, i.ad ilad from oyun.vyt_halk h join oyun.vyt_halk_tur ht on ht.kod = h.kod join oyun.iller i on i.id = h.il_id
            where h.durum = 'acik' and h.son <= t order by h.son limit 50 loop
    update oyun.vyt_halk set durum = 'kacti', kapandi = t where id = r.id;
    if (oyun.il_valisi(r.il_id)).id is not null then
      perform oyun.vali_etki(r.il_id, -oyun.vyt_p('halk_ceza'), 0);
      perform oyun.bildir((oyun.il_valisi(r.il_id)).hedef, format('📣 "%s" bildirimi yanıtsız kaldı; %s ilinde memnuniyet biraz düştü.', r.baslik, r.ilad), t);
    end if;
    m := m + 1;
  end loop;
  if saat between 9 and 21 then
    for r in select a.il_id, a.hedef, i.ad ilad from oyun.icisleri_atama a join oyun.iller i on i.id = a.il_id
              where a.tur = 'vali' and a.durum = 'aktif' and (a.bitis is null or a.bitis > t)
                and not exists (select 1 from oyun.vyt_halk h where h.il_id = a.il_id and (h.durum = 'acik' or h.olusturma > t - make_interval(hours => oyun.vyt_p('halk_ara_saat')::int)))
              order by random() limit 8 loop
      begin
        select * into k from oyun.vyt_halk_tur c where c.aktif and (c.aylar is null or ay = any (c.aylar))
           and c.kod not in (select z.kod from (select kod from oyun.vyt_halk where il_id = r.il_id order by id desc limit 4) z) order by random() limit 1;
        continue when k.kod is null;
        insert into oyun.vyt_halk(il_id, kod, olusturma, son) values (r.il_id, k.kod, t, t + make_interval(hours => oyun.vyt_p('halk_sure_saat')::int)) on conflict do nothing;
        if found then
          perform oyun.bildir(r.hedef, format('📣 %s halkından haber var: %s. 48 saat içinde Valilik › Yetkiler ekranından karar ver.', r.ilad, k.baslik), t);
          n := n + 1;
        end if;
      exception when others then perform oyun.tick_hata_yaz('vali_halk', sqlerrm, 'il ' || r.il_id); end;
    end loop;
  end if;
  return jsonb_build_object('yeni', n, 'kacan', m);
end $f$;

do $yama$
declare d text; y text;
begin
  d := pg_get_functiondef('public.vali_yetki(text,jsonb)'::regprocedure);
  if d not like '%vyt_islem_ek%' then
    y := replace(d, '  r := oyun.vyt_islem(p.id, p_islem, v);', $k$  if p_islem in ('okul_tatil', 'halk_coz', 'ihale_rapor') then
    r := oyun.vyt_islem_ek(p.id, p_islem, v);
    perform oyun.vali_yrd_islem_bildir(p.id, case p_islem when 'okul_tatil' then 'yarın için okul tatili ilanı' when 'halk_coz' then 'halk bildirimine çözüm kararı' else 'belediye ihalesi raporu' end);
    return r;
  end if;
  r := oyun.vyt_islem(p.id, p_islem, v);$k$);
    if y = d then raise exception 'vali_yetki yamalanamadı'; end if;
    execute y;
  end if;
  d := pg_get_functiondef('public.vali_yetki_durum()'::regprocedure);
  if d not like '%vyt_ek_durum%' then
    y := replace(d, E'  return v;\nend', E'  return v || oyun.vyt_ek_durum(il, x.id is not null, t);\nend');
    if y = d then raise exception 'vali_yetki_durum yamalanamadı'; end if;
    execute y;
  end if;
end $yama$;

insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif) values ('vali_halk', 'select oyun.vyt_halk_tick()', 10, 6, 139, true)
on conflict (adim) do update set komut = excluded.komut, periyot_dk = excluded.periyot_dk, ofset_dk = excluded.ofset_dk, aktif = true;

do $yetki$
declare r record;
begin
  for r in select p.oid::regprocedure fn from pg_proc p join pg_namespace n on n.oid = p.pronamespace where n.nspname = 'oyun' and p.proname like 'vyt\_%' loop
    execute format('revoke all on function %s from public, anon, authenticated', r.fn);
  end loop;
end $yetki$;
