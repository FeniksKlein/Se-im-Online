-- 31.12.2026 · OYUNCU ÖNERİLERİ 2 (Ercan ön izlemeyi görüp "Yayına al" dedi)
-- 11 avukata genel vekâlet (ekranı açıldı, dava açılınca avukat kendiliğinden vekil) · 13 bakanlıklara yeni ihaleler · 14 her ile kendi projesi
-- oyuncu_onerileri_1'den SONRA çalışır. Hiçbir oyuncu verisi değişmez.
set local lock_timeout = '4s';

/* ================= 13 · YENİ BAKANLIK İHALELERİ ================= kurallar aynı: kapalı zarf, en çok 3 açık ihale. Baraj ihalesi kapanan bakanlığa bağlı kalmıştı. */
alter table oyun.kamu_ihale_proje add column if not exists il_id smallint references oyun.iller(id);
update oyun.kamu_ihale_proje set bakanlik = 'ek_cf7e880bcda046' where kod = 'sulama' and bakanlik = 'tarim'
  and exists (select 1 from oyun.bakanliklar where kod = 'ek_cf7e880bcda046' and aktif) and not exists (select 1 from oyun.bakanliklar where kod = 'tarim' and aktif);
insert into oyun.kamu_ihale_proje(kod, ad, kurum, bakanlik, carpan, sure_gun, gelisim, memnuniyet, aciklama, sira, sektorler) values
  ('asm', 'Aile sağlığı merkezi', 'bakanlik', 'saglik', 2, 2, 0.5, 2, 'Mahallede doktor, aşı ve muayene.', 26, '{insaat}'),
  ('hastane_ek', 'Hastane ek binası', 'bakanlik', 'saglik', 4, 3, 1, 2, 'Var olan hastaneye yeni poliklinik ve yatak.', 27, '{insaat}'),
  ('genclik', 'Gençlik merkezi', 'bakanlik', 'ek_ad7aae55ee324d', 2, 2, 0.5, 2, 'Spor salonu, atölye ve çalışma odaları.', 28, '{insaat}'),
  ('muze_sahne', 'Müze ve sahne', 'bakanlik', 'ek_ad7aae55ee324d', 4, 3, 2, 1, 'Sergi salonu ve tiyatro sahnesi; ile gelen artar.', 29, '{insaat}'),
  ('stadyum', 'Stadyum', 'bakanlik', 'ek_ad7aae55ee324d', 8, 5, 2, 4, 'İlin maç ve konser alanı.', 30, '{insaat}'),
  ('millet_bahce', 'Millet bahçesi', 'bakanlik', 'ek_cf7e880bcda046', 2, 2, 0.5, 2, 'Ağaçlı yürüyüş yolu ve dinlenme alanı.', 31, '{insaat}'),
  ('geri_kazanim', 'Geri kazanım tesisi', 'bakanlik', 'ek_cf7e880bcda046', 3, 3, 1.5, 1, 'Kâğıt, cam ve metal yeniden kullanılır. İnşaat ve sanayi şirketleri girebilir.', 32, '{insaat,sanayi}'),
  ('teknopark', 'Teknopark', 'bakanlik', 'sanayi', 4, 3, 2.5, 0, 'Yazılım ve tasarım ofisleri. İnşaat ve bilişim şirketleri girebilir.', 33, '{insaat,teknoloji}'),
  ('arge_lab', 'Ar-Ge laboratuvarı', 'bakanlik', 'sanayi', 2, 2, 1.2, 0, 'Ölçüm ve deney altyapısı. Bilişim şirketleri kurar.', 34, '{teknoloji}'),
  ('kutuphane', 'Kütüphane ve etüt merkezi', 'bakanlik', 'egitim', 2, 2, 1, 1, 'Öğrencilere gece de açık çalışma yeri.', 35, '{insaat}'),
  ('kavsak', 'Köprülü kavşak', 'bakanlik', 'ulastirma', 3, 2, 1.5, 1, 'Şehir girişindeki trafiği açar.', 36, '{insaat}'),
  ('akilli_ulasim', 'Akıllı ulaşım yazılımı', 'bakanlik', 'ulastirma', 2, 2, 1, 0.5, 'Işıklar ve toplu taşıma tek merkezden yönetilir. Bilişim şirketleri yapar.', 37, '{teknoloji}'),
  ('afet_merkez', 'Afet koordinasyon merkezi', 'bakanlik', 'icisleri', 3, 3, 0.5, 2, 'Arama kurtarma ekipleri ve depo.', 38, '{insaat}'),
  ('hal_bina', 'Toptancı hali binası', 'bakanlik', 'ticaret', 2, 2, 1, 0.5, 'Soğuk depolu yeni hal.', 39, '{insaat}'),
  ('arabuluculuk', 'Arabuluculuk merkezi', 'bakanlik', 'adalet', 2, 2, 0.5, 1, 'Uyuşmazlıklar mahkemeye gitmeden çözülür.', 40, '{insaat}'),
  ('sgk_merkez', 'Sosyal güvenlik merkezi', 'bakanlik', 'calisma', 2, 2, 0.5, 1, 'Emeklilik ve sigorta işlemleri tek yerde.', 41, '{insaat}')
on conflict (kod) do nothing;

/* ================= 14 · İLİN PROJESİ ================= her ilin bir projesi: 8 günlük belediye geliri, ihaleyle inşaat şirketine, 4 gün; +3 gelişim +3 memnuniyet. Yenileme 60 günde bir, 3 günlük gelir, +1 memnuniyet. */
do $g$ declare i int := 0; x text; begin
  foreach x in array string_to_array('Adana|Narenciye ve Pamuk Müzesi;Adıyaman|Yeniden Yapım ve Dayanışma Merkezi;Afyonkarahisar|Termal Sağlık Merkezi;Ağrı|Dağcılık ve Kış Sporları Merkezi;Amasya|Yalıboyu Kültür Evi;Ankara|Başkent Gençlik Kampüsü;Antalya|Seracılık Araştırma Merkezi;Artvin|Doğa Yürüyüşü ve Rafting Merkezi;Aydın|İncir ve Zeytin Çarşısı;Balıkesir|Zeytinyağı Müzesi;Bilecik|Mermer Sanatları Atölyesi;Bingöl|Arıcılık ve Bal Merkezi;Bitlis|Nemrut Krater Gölü Tesisi;Bolu|Aşçılık Okulu;Burdur|Göl Koruma ve Kuş Gözlem Merkezi;Bursa|İpekçilik Müzesi;Çanakkale|Boğaz Kıyı Parkı;Çankırı|Tuz Mağarası Şifa Merkezi;Çorum|Leblebi Çarşısı;Denizli|Dokuma ve Tekstil Müzesi;Diyarbakır|Karpuz Hali ve Üretici Pazarı;Edirne|Kırkpınar Güreş Eğitim Merkezi;Elazığ|Hazar Gölü Su Sporları Merkezi;Erzincan|Bakırcılar Çarşısı;Erzurum|Buz Sporları Salonu;Eskişehir|Havacılık ve Bilim Parkı;Gaziantep|Mutfak Sanatları Merkezi;Giresun|Fındık Araştırma Merkezi;Gümüşhane|Pestil ve Köme Üretim Evi;Hakkari|Kayak ve Yayla Tesisi;Hatay|Medeniyetler Sofrası;Isparta|Gül Bahçesi ve Gülyağı Tesisi;Mersin|Balıkçı Barınağı ve Sahil Çarşısı;İstanbul|Deniz Ulaşımı Merkezi;İzmir|Kordon Kültür İskelesi;Kars|Peynir ve Kaz Yetiştirme Merkezi;Kastamonu|Ahşap Oymacılığı Okulu;Kayseri|Mantı ve Pastırma Çarşısı;Kırklareli|Bağcılık Merkezi;Kırşehir|Halk Ozanları Evi;Kocaeli|Sanayi ve Bilim Müzesi;Konya|Tohum ve Tarım Bankası;Kütahya|Çini Sanatları Okulu;Malatya|Kayısı Borsası;Manisa|Üzüm ve Mesir Çarşısı;Kahramanmaraş|Dondurma ve Bakır Çarşısı;Mardin|Taş İşçiliği Okulu;Muğla|Arıcılık ve Çam Balı Merkezi;Muş|Lale Ovası Seyir Alanı;Nevşehir|Balon Havalanma Merkezi;Niğde|Patates ve Elma Deposu;Ordu|Teleferik ve Yayla İstasyonu;Rize|Çay Müzesi ve Çay Evi;Sakarya|Bisiklet Vadisi;Samsun|Gençlik ve Bandırma İskelesi;Siirt|Fıstık İşleme Merkezi;Sinop|Gemi Maketçiliği Atölyesi;Sivas|Kilim ve Halı Atölyesi;Tekirdağ|Kiraz ve Bağ Festivali Alanı;Tokat|Yazmacılık Atölyesi;Trabzon|Hamsi ve Balıkçılık Müzesi;Tunceli|Munzur Doğa Merkezi;Şanlıurfa|İsot ve Müzik Evi;Uşak|Battaniye ve Kilim Çarşısı;Van|Kahvaltı Çarşısı ve Kedi Evi;Yozgat|Çamlık Mesire Alanı;Zonguldak|Madencilik Müzesi;Aksaray|Tuz Gölü Seyir Tesisi;Bayburt|Doğal Taş Atölyesi;Karaman|Türk Dili Evi;Kırıkkale|Meslek ve Makine Okulu;Batman|Petrol Müzesi;Şırnak|Şal Şapik Dokuma Evi;Bartın|Tel Kırma ve Ahşap Tekne Atölyesi;Ardahan|Çıldır Gölü Kızak Tesisi;Iğdır|Kayısı ve Kuş Cenneti Merkezi;Yalova|Çiçekçilik ve Sera Merkezi;Karabük|Safran Bahçesi;Kilis|Zeytin ve Bakır Çarşısı;Osmaniye|Yer Fıstığı Merkezi;Düzce|Fındık ve Doğa Parkı', ';') loop
    i := i + 1;
    if (select ad from oyun.iller where id = i) is distinct from split_part(x, '|', 1) then raise exception 'il sırası uymuyor: % / %', i, x; end if;
    insert into oyun.kamu_ihale_proje(kod, ad, kurum, carpan, sure_gun, gelisim, memnuniyet, aciklama, sira, il_id) values
      ('ilp_' || i, split_part(x, '|', 2), 'belediye', 8, 4, 3, 3, 'İlin kendi projesi. Tabelası şehirde kalır.', 100 + i, i),
      ('ily_' || i, split_part(x, '|', 2) || ' yenilemesi', 'belediye', 3, 2, 0, 1, 'İlin projesine bakım ve yenileme.', 200 + i, i) on conflict (kod) do nothing;
  end loop;
  if i <> 81 then raise exception '81 il bekleniyordu, % geldi', i; end if;
end $g$;
create table if not exists oyun.il_projesi(il_id smallint primary key references oyun.iller(id), isim text check (char_length(isim) between 5 and 40), isim_gizli boolean not null default false,
  durum text not null default 'yok' check (durum in ('yok', 'ihale', 'yapim', 'acik')), baskan uuid references oyun.profiller(id) on delete set null, ihale_id bigint references oyun.kamu_ihale(id), basla timestamptz, acilis timestamptz,
  yapan text, yenileme_ihale bigint references oyun.kamu_ihale(id), yenileme_at timestamptz, yenileyen uuid references oyun.profiller(id) on delete set null);

select oyun_yonetim.yama('public.ihale_ac(text,integer,integer)', $a$  if coalesce(pr.sektorler, '{insaat}') <> '{insaat}' and not oyun.dunya_faz2()$a$, $b$  if pr.il_id is not null and coalesce(current_setting('oyun.il_projesi', true), '') <> '1' then raise exception 'İlin projesi, belediye başkanının Şehir Yönetimi ekranından başlatılır.'; end if; /*IL_PROJESI*/
  if pr.bakanlik = 'savunma' and coalesce(pr.sektorler, '{insaat}') <> '{insaat}' and not oyun.dunya_faz2()$b$);
select oyun_yonetim.yama('public.ihale_ekrani()', $a$from oyun.kamu_ihale_proje pr where ((pr.kurum$a$, $b$from oyun.kamu_ihale_proje pr where pr.il_id is null and ((pr.kurum$b$);
select oyun_yonetim.yama('public.ihale_ekrani()', $a$and (coalesce(pr.sektorler, '{insaat}') = '{insaat}' or$a$, $b$and (pr.bakanlik is distinct from 'savunma' or coalesce(pr.sektorler, '{insaat}') = '{insaat}' or$b$);

create or replace function oyun.il_projesi_engel(p_il int, p_tur text) returns text language plpgsql stable set search_path = '' as $f$
declare j oyun.il_projesi; t timestamptz := oyun.simdi(); s timestamptz;
begin
  select * into j from oyun.il_projesi where il_id = p_il;
  if p_tur = 'yeni' and coalesce(j.durum, 'yok') <> 'yok' then return case j.durum when 'acik' then 'Bu il projesini zaten yaptı.' else 'İlin projesi sürüyor.' end; end if;
  if p_tur = 'yenile' then
    if j.durum is distinct from 'acik' then return 'Önce ilin projesi açılmalı.'; end if;
    if exists (select 1 from oyun.kamu_ihale where id = j.yenileme_ihale and durum in ('acik', 'yapim')) then return 'Yenileme sürüyor.'; end if;
    s := greatest(j.acilis, j.yenileme_at) + interval '60 days';
    if s > t then return format('Yenileme %s tarihinde açılır.', to_char(s at time zone 'Europe/Istanbul', 'DD.MM.YYYY')); end if;
  end if;
  if oyun.bel_secim_kilidi(true) is not null then return oyun.bel_secim_kilidi(true); end if;
  if exists (select 1 from oyun.secimler x where x.tur = 'bel' and (not x.ara or x.hedef_il_id = p_il) and x.oy_bas > t and x.oy_bas <= t + interval '48 hours') then return 'Belediye seçimine 48 saatten az kaldı. Yeni proje başlatılamaz.'; end if;
  return null;
end $f$;
create or replace function oyun.il_projesi_isim(p_isim text) returns text language plpgsql stable set search_path = '' as $f$
declare a text := btrim(regexp_replace(coalesce(p_isim, ''), '\s+', ' ', 'g')); s text;
begin
  if char_length(a) not between 5 and 40 then raise exception 'Projenin adı 5 ile 40 karakter arasında olmalı.'; end if;
  if a !~ '^[A-Za-zÇĞİÖŞÜçğıöşüÂÎÛâîû0-9'' .-]+$' then raise exception 'Adda yalnız harf, rakam, boşluk, nokta ve tire olabilir.'; end if;
  if oyun.kufurlu(a) then raise exception 'Bu ad uygun değil. Başka bir ad dene.'; end if;
  s := oyun.sade(a);
  if exists (select 1 from oyun.partiler pa where not pa.kapali and (char_length(oyun.sade(pa.ad)) >= 6 and position(oyun.sade(pa.ad) in s) > 0 or char_length(pa.kisa) >= 2 and pa.kisa = any(regexp_split_to_array(a, '[ .-]+')))) then raise exception 'Projeye parti adı verilemez.'; end if;
  if exists (select 1 from oyun.profiller pr where position(' ' in btrim(coalesce(pr.ad_soyad, ''))) > 0 and char_length(oyun.sade(pr.ad_soyad)) >= 7 and position(oyun.sade(pr.ad_soyad) in s) > 0) then raise exception 'Projeye yaşayan bir kişinin adı verilemez.'; end if;
  return a;
end $f$;

create or replace function public.il_projesi_durum(p_il int default null) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); bel smallint; i int; j oyun.il_projesi; pr oyun.kamu_ihale_proje; py oyun.kamu_ihale_proje; x oyun.kamu_ihale; m boolean; ben boolean; tl numeric := oyun.pazar_tl_milyar();
begin
  select il_id into bel from oyun.makamlar where tur = 'bel' and user_id = p.id and bit is null limit 1;
  i := coalesce(p_il, bel); if i is null then return null; end if; ben := coalesce(bel = i, false);
  select * into pr from oyun.kamu_ihale_proje where kod = 'ilp_' || i; if pr.kod is null then return null; end if;
  select * into j from oyun.il_projesi where il_id = i;
  select * into x from oyun.kamu_ihale where id = case when j.durum = 'acik' then j.yenileme_ihale else j.ihale_id end and durum in ('acik', 'yapim');
  m := coalesce(p.yonetici, false) or exists (select 1 from oyun.moderatorler o where o.user_id = p.id and 'sikayet' = any(o.yetkiler));
  return jsonb_build_object('il_id', i, 'il', (select ad from oyun.iller where id = i), 'proje', pr.ad, 'durum', coalesce(j.durum, 'yok'), 'isim', case when not j.isim_gizli then j.isim end,
    'baskan', oyun.gorunen_ad(j.baskan), 'acilis', j.acilis, 'yapan', j.yapan, 'yenileme_at', j.yenileme_at, 'yenileyen', oyun.gorunen_ad(j.yenileyen), 'mod', m,
    'is', case when x.id is not null then jsonb_build_object('id', x.id, 'durum', x.durum, 'bit', x.bit, 'teslim', x.teslim_at, 'teklif', x.teklif_say, 'yenileme', x.proje like 'ily_%') end)
    || case when not ben then '{}'::jsonb else (select jsonb_build_object('benim', true, 'kasa', d.kasa) from oyun.il_durum d where d.il_id = i)
      || jsonb_build_object('gelisim', pr.gelisim, 'memnuniyet', pr.memnuniyet, 'sure', pr.sure_gun, 'butce', oyun.ihale_butce(pr, i::smallint), 'tavan', round(oyun.ihale_butce(pr, i::smallint) * tl, -3), 'engel', oyun.il_projesi_engel(i, 'yeni'))
      || case when j.durum = 'acik' then (select jsonb_build_object('yenile', jsonb_build_object('butce', oyun.ihale_butce(y, i::smallint), 'tavan', round(oyun.ihale_butce(y, i::smallint) * tl, -3), 'sure', y.sure_gun, 'memnuniyet', y.memnuniyet, 'engel', oyun.il_projesi_engel(i, 'yenile'))) from oyun.kamu_ihale_proje y where y.kod = 'ily_' || i) else '{}'::jsonb end end;
end $f$;
create or replace function public.il_projesi_baslat(p_isim text, p_saat int default 24, p_yenile boolean default false) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.profilim(); i smallint; e text; a text; r jsonb; t timestamptz := oyun.simdi();
begin
  select il_id into i from oyun.makamlar where tur = 'bel' and user_id = p.id and bit is null limit 1; if i is null then raise exception 'İlin projesini yalnız belediye başkanı başlatır.'; end if;
  perform pg_advisory_xact_lock(hashtext('il_projesi'), i);
  e := oyun.il_projesi_engel(i, case when p_yenile then 'yenile' else 'yeni' end); if e is not null then raise exception '%', e; end if;
  if not coalesce(p_yenile, false) then a := oyun.il_projesi_isim(p_isim); end if;
  perform set_config('oyun.il_projesi', '1', true);
  r := public.ihale_ac(case when p_yenile then 'ily_' else 'ilp_' end || i, i, p_saat);
  perform set_config('oyun.il_projesi', '', true);
  if p_yenile then update oyun.il_projesi set yenileme_ihale = (r ->> 'id')::bigint, yenileyen = p.id where il_id = i;
  else insert into oyun.il_projesi(il_id, isim, durum, baskan, ihale_id, basla) values (i, a, 'ihale', p.id, (r ->> 'id')::bigint, t)
    on conflict (il_id) do update set isim = excluded.isim, isim_gizli = false, durum = 'ihale', baskan = excluded.baskan, ihale_id = excluded.ihale_id, basla = excluded.basla; end if;
  return public.il_projesi_durum(i);
end $f$;
create or replace function public.il_projesi_ad_kaldir(p_il int) returns jsonb language plpgsql security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.yetki_zorunlu('sikayet'); j oyun.il_projesi;
begin
  update oyun.il_projesi set isim_gizli = true where il_id = p_il and isim is not null and not isim_gizli returning * into j; if j.il_id is null then raise exception 'Kaldırılacak bir ad yok.'; end if;
  if j.baskan is not null then perform oyun.bildir(j.baskan, format('Projeye verdiğin "%s" adı kurallara uymadığı için kaldırıldı. Proje kendi adıyla görünecek.', j.isim), oyun.simdi()); end if;
  return public.il_projesi_durum(p_il);
end $f$;
-- İhale ilerledikçe projenin durumu da ilerler; açılış o ilde yaşayan herkese haber verilir.
create or replace function oyun.il_projesi_ihale() returns trigger language plpgsql set search_path = '' as $f$
declare j oyun.il_projesi; pr text; ila text; t timestamptz := oyun.simdi();
begin
  if new.proje like 'ily\_%' then
    if new.durum = 'tamam' then update oyun.il_projesi set yenileme_at = coalesce(new.teslim_at, t) where yenileme_ihale = new.id; end if; return null;
  end if;
  if new.durum = 'yapim' then update oyun.il_projesi set durum = 'yapim' where ihale_id = new.id;
  elsif new.durum in ('teklifsiz', 'iptal') then update oyun.il_projesi set durum = 'yok' where ihale_id = new.id;
  elsif new.durum = 'tamam' then
    update oyun.il_projesi set durum = 'acik', acilis = coalesce(new.teslim_at, t), yapan = (select ad from oyun.sirketler where id = new.kazanan) where ihale_id = new.id returning * into j; if j.il_id is null then return null; end if;
    select ad into pr from oyun.kamu_ihale_proje where kod = new.proje; select ad into ila from oyun.iller where id = j.il_id;
    insert into oyun.bildirimler(user_id, zaman, metin) select o.id, t, format('%s Belediyesi "%s" projesini açtı: %s. Tabelası şehrin sayfasında.', ila, case when j.isim_gizli then pr else j.isim end, pr)
      from oyun.profiller o where o.il_id = j.il_id and not coalesce(o.yasakli, false) and o.son_gorulme > t - interval '30 days';
  end if;
  return null;
end $f$;
create or replace trigger il_projesi_ihale after update of durum on oyun.kamu_ihale for each row when (new.proje ~ '^il[py]_' and new.durum is distinct from old.durum) execute function oyun.il_projesi_ihale();

/* ================= 11 · GENEL VEKÂLET ================= sunucusu 27.12'de kurulmuştu (depoya da buradan giriyor); ekranı bu sürümde. */
create table if not exists oyun.genel_vekalet(id bigint generated always as identity primary key, muvekkil uuid not null references oyun.profiller(id) on delete cascade, avukat uuid not null references oyun.profiller(id) on delete cascade, gun int not null check (gun between 1 and 30),
  dava_ac boolean not null default false, durum text not null default 'bekliyor' check (durum in ('bekliyor', 'aktif', 'ret', 'bitti')), olusturma timestamptz not null, son_yanit timestamptz not null, basla timestamptz, bitis timestamptz, kapanma timestamptz, kapatan uuid, check (muvekkil <> avukat));
create index if not exists genel_vekalet_avukat on oyun.genel_vekalet(avukat) where durum in ('bekliyor', 'aktif');
create index if not exists genel_vekalet_muvekkil on oyun.genel_vekalet(muvekkil) where durum in ('bekliyor', 'aktif');
alter table oyun.hukuk_ayar add column if not exists genel_vekalet_acik boolean not null default false;
CREATE OR REPLACE FUNCTION oyun.genel_vekalet_acik_mi()
 RETURNS void
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
begin
  if not coalesce((select genel_vekalet_acik from oyun.hukuk_ayar where id = 1), false) then
    raise exception 'Genel vekâlet bir sonraki uygulama güncellemesiyle açılacak.';
  end if;
end $function$
;
CREATE OR REPLACE FUNCTION oyun.genel_vekalet_kur(g oyun.genel_vekalet, p_dava bigint, p_taraf text, p_aciklama text)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
declare tid bigint;
begin
  insert into oyun.avukat_teklifleri(dava_id, avukat_id, taraf, tutar, prim_orani, aciklama, durum, kabul_at)
  values (p_dava, g.avukat, p_taraf, 0, 0, p_aciklama, 'kabul', now()) returning id into tid;
  perform set_config('oyun.vekalet_kaynak', 'genel', true);
  insert into oyun.avukat_vekaletleri(teklif_id, dava_id, avukat_id, muvekkil, taraf, ucret, prim_orani)
  values (tid, p_dava, g.avukat, g.muvekkil, p_taraf, 0, 0);
  perform set_config('oyun.vekalet_kaynak', '', true);
  update oyun.avukat_teklifleri set durum = 'iptal' where dava_id = p_dava and taraf = p_taraf and id <> tid and durum = 'bekliyor';
end $function$
;
CREATE OR REPLACE FUNCTION public.genel_vekalet_durum()
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi();
begin
  return jsonb_build_object(
    'acik', coalesce((select genel_vekalet_acik from oyun.hukuk_ayar where id = 1), false),
    'gunler', jsonb_build_array(7, 14, 30),
    'avukat_miyim', oyun.avukat_mi(p.id),
    'verdigim', coalesce((select jsonb_agg(jsonb_build_object('id', g.id, 'avukat', oyun.kad(g.avukat), 'durum', g.durum, 'gun', g.gun,
        'dava_ac', g.dava_ac, 'son_yanit', g.son_yanit, 'bitis', g.bitis) order by g.id desc)
      from oyun.genel_vekalet g where g.muvekkil = p.id
       and ((g.durum = 'bekliyor' and g.son_yanit > t) or (g.durum = 'aktif' and g.bitis > t))), '[]'::jsonb),
    'aldigim', coalesce((select jsonb_agg(jsonb_build_object('id', g.id, 'muvekkil', oyun.kad(g.muvekkil), 'durum', g.durum, 'gun', g.gun,
        'dava_ac', g.dava_ac, 'son_yanit', g.son_yanit, 'bitis', g.bitis,
        'davalar', case when g.durum = 'aktif' then (select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'taraf', x.taraf, 'tur', x.tur, 'durum', x.durum,
              'savunma_son', x.savunma_son, 'istinaf_son', x.istinaf_son,
              'vekil', (select oyun.kad(v.avukat_id) from oyun.avukat_vekaletleri v where v.dava_id = x.id and v.taraf = x.taraf and v.aktif limit 1)) order by x.id desc), '[]'::jsonb)
            from (select d.id, d.tur, d.durum, d.savunma_son, d.istinaf_son, case when d.davali = g.muvekkil then 'davali' else 'davaci' end taraf
                    from oyun.adliye_davalar d
                   where (d.davali = g.muvekkil or (d.davaci = g.muvekkil and d.davaci_parti is null and d.davaci_bakanlik is null and not coalesce(d.kamu, false)))
                     and (d.durum = 'acik' or (d.durum = 'karar' and not coalesce(d.kesin, false) and d.istinaf_son > t))
                   order by d.id desc limit 20) x) end) order by g.id desc)
      from oyun.genel_vekalet g where g.avukat = p.id
       and ((g.durum = 'bekliyor' and g.son_yanit > t) or (g.durum = 'aktif' and g.bitis > t))), '[]'::jsonb));
end $function$
;
CREATE OR REPLACE FUNCTION public.genel_vekalet_ver(p_kad text, p_gun integer, p_dava_ac boolean DEFAULT false)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); u uuid;
begin
  perform oyun.genel_vekalet_acik_mi();
  if p_gun is null or p_gun not in (7, 14, 30) then raise exception 'Süre 7, 14 ya da 30 gün olabilir.'; end if;
  select id into u from oyun.profiller where lower(kad) = lower(btrim(coalesce(p_kad, ''))) and not yasakli;
  if u is null or not oyun.avukat_mi(u) then raise exception 'Mesleği icra edebilen böyle bir avukat bulunamadı.'; end if;
  if u = p.id then raise exception 'Kendine vekâlet veremezsin.'; end if;
  if exists (select 1 from oyun.engellemeler e where (e.engelleyen = u and e.engellenen = p.id) or (e.engelleyen = p.id and e.engellenen = u)) then
    raise exception 'Bu avukata vekâlet veremezsin.';
  end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('genel_vekalet'), pg_catalog.hashtext(p.id::text));
  if exists (select 1 from oyun.genel_vekalet g where g.muvekkil = p.id
             and ((g.durum = 'bekliyor' and g.son_yanit > t) or (g.durum = 'aktif' and g.bitis > t))) then
    raise exception 'Zaten geçerli ya da yanıt bekleyen bir genel vekâletin var. Yenisini vermek için önce onu bitir.';
  end if;
  if (select count(*) from oyun.genel_vekalet g where g.muvekkil = p.id and g.olusturma > t - interval '24 hours') >= 5 then
    raise exception 'Bir günde en fazla 5 kez vekâlet teklif edebilirsin.';
  end if;
  insert into oyun.genel_vekalet(muvekkil, avukat, gun, dava_ac, olusturma, son_yanit)
  values (p.id, u, p_gun, coalesce(p_dava_ac, false), t, t + interval '72 hours');
  perform oyun.bildir(u, format('%s sana %s günlük genel vekâlet vermek istiyor%s. Adliye bölümünden 72 saat içinde kabul et ya da reddet.',
    p.kad, p_gun, case when p_dava_ac then ' (adına dava açma yetkisiyle)' else '' end), t);
  return public.genel_vekalet_durum();
end $function$
;
CREATE OR REPLACE FUNCTION public.genel_vekalet_yanit(p_id bigint, p_kabul boolean)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); g oyun.genel_vekalet; e text;
begin
  perform oyun.genel_vekalet_acik_mi();
  select * into g from oyun.genel_vekalet where id = p_id for update;
  if g.id is null or g.avukat <> p.id or g.durum <> 'bekliyor' or g.son_yanit <= t then raise exception 'Yanıtlayabileceğin bir vekâlet teklifi yok.'; end if;
  if not coalesce(p_kabul, false) then
    update oyun.genel_vekalet set durum = 'ret', kapanma = t, kapatan = p.id where id = g.id;
    perform oyun.bildir(g.muvekkil, format('Av. %s genel vekâlet teklifini kabul etmedi.', p.kad), t);
    return public.genel_vekalet_durum();
  end if;
  e := coalesce(oyun.avukat_engel(p.id), oyun.avukat_buro_engel(p.id));
  if e is not null then raise exception '%', e; end if;
  update oyun.genel_vekalet set durum = 'aktif', basla = t, bitis = t + make_interval(days => g.gun) where id = g.id;
  perform oyun.bildir(g.muvekkil, format('Av. %s genel vekâletini kabul etti; %s gün geçerli. İstediğin an Adliye bölümünden geri alabilirsin.', p.kad, g.gun), t);
  return public.genel_vekalet_durum();
end $function$
;
CREATE OR REPLACE FUNCTION public.genel_vekalet_bitir(p_id bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); g oyun.genel_vekalet; v record;
begin
  select * into g from oyun.genel_vekalet where id = p_id for update;
  if g.id is null or p.id not in (g.muvekkil, g.avukat) or g.durum not in ('bekliyor', 'aktif') then raise exception 'Bitirebileceğin bir genel vekâlet yok.'; end if;
  update oyun.genel_vekalet set durum = 'bitti', kapanma = t, kapatan = p.id where id = g.id;
  -- genel vekâletle üstlenilen dosyalar da birlikte biter; avukat çekildiyse müvekkilin süresi korunur
  for v in update oyun.avukat_vekaletleri x set aktif = false, iptal_at = now()
            where x.muvekkil = g.muvekkil and x.avukat_id = g.avukat and x.aktif and x.kaynak = 'genel' returning x.dava_id, x.taraf loop
    if p.id = g.avukat then perform oyun.avukat_sure_koru(v.dava_id, v.taraf, t, 24); end if;
  end loop;
  if p.id = g.muvekkil then perform oyun.bildir(g.avukat, format('%s genel vekâletini geri aldı.', p.kad), t);
  else perform oyun.bildir(g.muvekkil, format('Av. %s genel vekâletten çekildi. Açık dosyaların varsa süreleri korunarak uzatıldı.', p.kad), t); end if;
  return public.genel_vekalet_durum();
end $function$
;
CREATE OR REPLACE FUNCTION public.genel_vekalet_ustlen(p_id bigint, p_dava bigint)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); g oyun.genel_vekalet; d oyun.adliye_davalar; tr text; e text;
begin
  perform oyun.genel_vekalet_acik_mi();
  select * into g from oyun.genel_vekalet where id = p_id for update;
  if g.id is null or g.avukat <> p.id or g.durum <> 'aktif' or g.bitis <= t then raise exception 'Geçerli bir genel vekâletin yok.'; end if;
  e := coalesce(oyun.avukat_engel(p.id), oyun.avukat_buro_engel(p.id));
  if e is not null then raise exception '%', e; end if;
  select * into d from oyun.adliye_davalar where id = p_dava for update;
  tr := case when d.davali = g.muvekkil then 'davali'
             when d.davaci = g.muvekkil and d.davaci_parti is null and d.davaci_bakanlik is null and not coalesce(d.kamu, false) then 'davaci' end;
  if d.id is null or tr is null then raise exception 'Bu dava müvekkilinin kişisel davası değil.'; end if;
  if not (d.durum = 'acik' or (d.durum = 'karar' and not coalesce(d.kesin, false) and d.karar <> 'dusme' and t <= coalesce(d.istinaf_son, t))) then raise exception 'Dava kapandı.'; end if;
  if oyun.dava_muvekkil_mi(d, 'davaci', p.id) or oyun.dava_muvekkil_mi(d, 'davali', p.id) then raise exception 'Tarafı olduğun davada vekil olamazsın.'; end if;
  if exists (select 1 from oyun.avukat_vekaletleri where dava_id = d.id and taraf = tr and aktif) then raise exception 'Bu tarafın zaten avukatı var.'; end if;
  if exists (select 1 from oyun.avukat_vekaletleri where dava_id = d.id and avukat_id = p.id and aktif) then raise exception 'Aynı avukat karşı tarafı temsil edemez.'; end if;
  perform oyun.genel_vekalet_kur(g, d.id, tr, 'Genel vekâlet #' || g.id);
  perform oyun.bildir(g.muvekkil, format('Av. %s genel vekâletinle Dava #%s dosyanı üstlendi (ücretsiz).', p.kad, d.id), t);
  return public.genel_vekalet_durum();
end $function$
;
CREATE OR REPLACE FUNCTION public.genel_vekalet_dava_ac(p_id bigint, p_hedef_tur text, p_hedef text, p_tur text, p_iddia text, p_delil text, p_tazminat numeric DEFAULT NULL::numeric)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
declare p oyun.profiller := oyun.profilim(); t timestamptz := oyun.simdi(); g oyun.genel_vekalet; e text; h numeric; onceki text; r jsonb; yeni bigint;
begin
  perform oyun.genel_vekalet_acik_mi();
  select * into g from oyun.genel_vekalet where id = p_id for update;
  if g.id is null or g.avukat <> p.id or g.durum <> 'aktif' or g.bitis <= t then raise exception 'Geçerli bir genel vekâletin yok.'; end if;
  if not g.dava_ac then raise exception 'Müvekkilin sana adına dava açma yetkisi vermemiş.'; end if;
  e := coalesce(oyun.avukat_engel(p.id), oyun.avukat_buro_engel(p.id));
  if e is not null then raise exception '%', e; end if;
  if p_hedef_tur = 'oyuncu' and lower(btrim(coalesce(p_hedef, ''))) = lower(p.kad) then raise exception 'Tarafı olduğun davada vekil olamazsın.'; end if;
  h := coalesce((select harc from oyun.mahkeme_ayar), 0);
  if h > 0 and coalesce((select para from oyun.cuzdan where user_id = g.muvekkil), 0) < h then
    raise exception 'Müvekkilin cüzdanında dava harcı (% ₺) yok; müvekkiline haber ver.', oyun.tl(h);
  end if;
  onceki := oyun.vekil_basla(g.muvekkil, p.id);
  if p_hedef_tur in ('sirket','dernek','belediye','makam','bakanlik','gazete') then
    r := public.adliye_kurum_dava_ac(p_hedef_tur, p_hedef, p_tur, p_iddia, p_delil, null, p_tazminat);
  elsif p_tur = 'tazminat' then r := public.adliye_tazminat_davasi_ac(p_hedef, p_tazminat, p_iddia, p_delil);
  else r := public.adliye_dava_ac(p_hedef_tur, p_hedef, p_tur, p_iddia, p_delil, null); end if;
  perform oyun.vekil_bitir(onceki);
  yeni := (r ->> 'id')::bigint;
  perform oyun.genel_vekalet_kur(g, yeni, 'davaci', 'Genel vekâlet #' || g.id || ' ile dava açılışı');
  perform oyun.bildir(g.muvekkil, format('Av. %s genel vekâletinle senin adına Dava #%s dosyasını açtı%s. İstemiyorsan genel vekâleti Adliye bölümünden geri alabilirsin.',
    p.kad, yeni, case when h > 0 then format('; %s ₺ harç cüzdanından ödendi', oyun.tl(h)) else '' end), t);
  return jsonb_build_object('tamam', true, 'dava_id', yeni);
end $function$
;
-- Müvekkile kişisel dava açılınca avukatı kendiliğinden vekil olur; olamıyorsa (engel, çıkar çatışması, kurum davası) yalnız haber verilir.
create or replace function oyun.tg_genel_vekalet_dava() returns trigger language plpgsql set search_path = '' as $f$
declare g oyun.genel_vekalet; k boolean := false; t timestamptz := oyun.simdi();
begin
  begin
    select * into g from oyun.genel_vekalet x where x.muvekkil = new.davali and x.durum = 'aktif' and x.bitis > t and x.avukat is distinct from new.davaci and coalesce(current_setting('oyun.vekil_islem', true), '') <> x.avukat::text order by x.id desc limit 1;
    if g.id is null then return null; end if;
    if new.davali_kurum_tur is null and coalesce((select genel_vekalet_acik from oyun.hukuk_ayar where id = 1), false) and coalesce(oyun.avukat_engel(g.avukat), oyun.avukat_buro_engel(g.avukat)) is null
       and not oyun.dava_muvekkil_mi(new, 'davaci', g.avukat) and not oyun.dava_muvekkil_mi(new, 'davali', g.avukat)
       and not exists (select 1 from oyun.avukat_vekaletleri v where v.dava_id = new.id and v.aktif and (v.taraf = 'davali' or v.avukat_id = g.avukat)) then
      begin perform oyun.genel_vekalet_kur(g, new.id, 'davali', 'Genel vekâlet #' || g.id); k := true; exception when others then raise warning 'genel vekalet kur: %', sqlerrm; end;
    end if;
    if k then
      perform oyun.bildir(g.avukat, format('Müvekkilin %s hakkında Dava #%s açıldı. Genel vekâletinle dosyanın vekili oldun; savunmayı sen yazacaksın (Adliye).', oyun.kad(g.muvekkil), new.id), t);
      perform oyun.bildir(g.muvekkil, format('Dava #%s için Av. %s genel vekâletinle vekilin oldu.', new.id, oyun.kad(g.avukat)), t);
    else perform oyun.bildir(g.avukat, format('Müvekkilin %s hakkında Dava #%s açıldı. Uygunsa dosyayı Adliye bölümünden üstlenebilirsin.', oyun.kad(g.muvekkil), new.id), t); end if;
  exception when others then raise warning 'tg_genel_vekalet_dava: %', sqlerrm; -- vekâlet kurulamazsa dava yine açılır
  end;
  return null;
end $f$;
drop trigger if exists genel_vekalet_dava on oyun.adliye_davalar;
create trigger genel_vekalet_dava after insert on oyun.adliye_davalar for each row when (new.davali is not null) execute function oyun.tg_genel_vekalet_dava();

do $g$ declare r text; f regprocedure; begin
  foreach r in array array['il_projesi','genel_vekalet'] loop execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and (p.proname in ('il_projesi_durum','il_projesi_baslat','il_projesi_ad_kaldir') or p.proname like 'genel\_vekalet\_%') loop execute format('revoke all on function %s from public, anon', f); execute format('grant execute on function %s to authenticated, service_role', f); end loop;
  for f in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and (p.proname in ('il_projesi_engel','il_projesi_isim','il_projesi_ihale','tg_genel_vekalet_dava') or p.proname like 'genel\_vekalet\_%') loop execute format('revoke all on function %s from public, anon, authenticated', f); end loop;
end $g$;
update oyun.hukuk_ayar set genel_vekalet_acik = true where id = 1;
