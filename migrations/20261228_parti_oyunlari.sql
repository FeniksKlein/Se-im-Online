-- 28.12.2026 · PARTİ OYUNLARI: KULAKTAN KULAĞA MANŞET ve TERCÜMAN (Oyun Salonu'nun 3. ve 4. oyunu; Ercan: "Tüm oyunları sırası ile yapmaya başla yayına al … oynamayanlar seyirci olarak izleyebilsin")
-- Ekran: www/parti_oyun.js (window.PRT), lobi ve bekleme odası: www/oyun_salonu.js. zz_20261228_buyuk_duvar.sql'den SONRA çalışır.
-- KALICI KURALLAR
--  1) Para, kıdem ve bahis yoktur; sıralama tablosu yoktur. Amaç gülmek.
--  2) Süreyi ve sırayı sunucu tutar. Bağlantısı kopan oyundan DÜŞMEZ: süresi dolunca yerine hazır metin yazılır; üst üste iki kez dolarsa "uykuda" sayılır (kimse onu beklemez), ekrana dokununca ya da geri gelince kaldığı yerden devam eder.
--  3) Seyirci yazıları oyun bitene kadar oyunculara gönderilmez. Tercüman'da liderin gerçek sözünü yalnız lider ve seyirciler görür; oyuncuya sonuç ekranından önce GÖNDERİLMEZ (po_json).
--  4) Yazılar sohbetin süzgecinden geçer (metin_temizle, bağlantı, gözaltı, görevli taklidi). Çizim yalnız çizgi olarak saklanır (biçimi denetlenir), resim yüklenemez.
--  5) Bir oyuncu aynı anda tek odada oynar. Tercüman'da eksik koltuklar bilgisayar oyuncuyla doldurulabilir; Manşet en az 3 gerçek oyuncu ister (bilgisayar çizemez).
-- Sinyal anahtarları: 'yayin:po:<oda>' ve 'yayin:kht:salon' (lobi ortak).
create table if not exists oyun.po_ayar (id boolean primary key default true check (id), en_az smallint not null default 3, en_cok smallint not null default 8, pay_sn int not null default 4, min_surum text not null default '2026.12.28-13',
  sure jsonb not null default '{"yaz":50,"ciz":80,"tahmin":45,"goster":4,"lider":50,"cevir":60,"oyla":30,"sonuc":16}');
insert into oyun.po_ayar(id) values (true) on conflict do nothing;
create table if not exists oyun.po_havuz (id int generated always as identity primary key, tur text not null check (tur in ('manset','tahmin','soru','lider','ceviri')), metin text not null, unique (tur, metin));
create table if not exists oyun.po_oda (
  id bigint generated always as identity primary key, oyun text not null check (oyun in ('manset','tercuman')), ad text, davetli boolean not null default false, izlenir boolean not null default true,
  sahip uuid references oyun.profiller(id) on delete set null, durum text not null default 'bekliyor' check (durum in ('bekliyor','oyunda','bitti','iptal')),
  asama text not null default 'bekle', adim smallint not null default 0, adim_s smallint not null default 0, tur smallint not null default 0, tur_s smallint not null default 0, son_at timestamptz, sn int, rev int not null default 0,
  veri jsonb not null default '{}', tepki int[] not null default '{0,0,0,0}', olusturma timestamptz not null, gorulme timestamptz not null, baslama timestamptz, bitis timestamptz
);
create index if not exists po_oda_acik on oyun.po_oda(durum, son_at) where durum in ('bekliyor','oyunda');
create index if not exists po_oda_bitis on oyun.po_oda(bitis) where durum in ('bitti','iptal');
create table if not exists oyun.po_uye (
  oda_id bigint not null references oyun.po_oda(id) on delete cascade, koltuk smallint not null, user_id uuid references oyun.profiller(id) on delete cascade, bot text,
  acik boolean not null default true, uyur boolean not null default false, ih smallint not null default 0, puan int not null default 0, son timestamptz not null, primary key (oda_id, koltuk), check ((user_id is null) <> (bot is null))
);
create unique index if not exists po_uye_tek on oyun.po_uye(user_id) where acik and user_id is not null;
create index if not exists po_uye_kisi on oyun.po_uye(user_id);
-- Manşet: tur = gazete (zincir), adim = sayfa. Tercüman: tur = tur, adim 0 lider / 1 çeviri / 2 oy.
create table if not exists oyun.po_is (
  oda_id bigint not null references oyun.po_oda(id) on delete cascade, tur smallint not null, adim smallint not null, koltuk smallint not null, user_id uuid references oyun.profiller(id) on delete set null,
  metin text, cizim text, ek text, hedef smallint, oto boolean not null default false, gizli boolean not null default false, zaman timestamptz not null default clock_timestamp(), primary key (oda_id, tur, adim, koltuk)
);
create table if not exists oyun.po_oy (oda_id bigint not null references oyun.po_oda(id) on delete cascade, tur smallint not null, adim smallint not null, user_id uuid not null references oyun.profiller(id) on delete cascade, hedef smallint, primary key (oda_id, tur, adim, user_id));
create table if not exists oyun.po_davet (oda_id bigint not null references oyun.po_oda(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, davet_eden uuid not null references oyun.profiller(id) on delete cascade, zaman timestamptz not null, red boolean not null default false, primary key (oda_id, user_id));
create index if not exists po_davet_kisi on oyun.po_davet(user_id, zaman desc);
create index if not exists po_davet_eden on oyun.po_davet(davet_eden, zaman desc);
create table if not exists oyun.po_seyirci (id bigint generated always as identity primary key, oda_id bigint not null references oyun.po_oda(id) on delete cascade, user_id uuid not null references oyun.profiller(id) on delete cascade, metin text not null check (char_length(metin) <= 140), gizli boolean not null default false, zaman timestamptz not null default clock_timestamp());
create index if not exists po_seyirci_oda on oyun.po_seyirci(oda_id, id desc);
create index if not exists po_seyirci_kisi on oyun.po_seyirci(user_id, zaman desc);
create unlogged table if not exists oyun.po_izle (oda_id bigint not null, user_id uuid not null, son timestamptz not null, tepki timestamptz, primary key (oda_id, user_id));
do $g$ declare r text; begin
  foreach r in array array['po_ayar','po_havuz','po_oda','po_uye','po_is','po_oy','po_davet','po_seyirci','po_izle'] loop
    execute format('alter table oyun.%I enable row level security', r); execute format('revoke all on oyun.%I from public, anon, authenticated', r);
  end loop;
  if to_regprocedure('oyun.baglanti_engel_trg()') is not null then
    execute $t$create or replace trigger baglanti_engel before insert on oyun.po_seyirci for each row execute function oyun.baglanti_engel_trg('user_id')$t$;
    execute $t$create or replace trigger baglanti_engel before insert or update of metin on oyun.po_is for each row when (new.metin is not null and not new.oto) execute function oyun.baglanti_engel_trg('user_id','metin')$t$;
    execute $t$create or replace trigger baglanti_engel before insert or update of ad on oyun.po_oda for each row when (new.ad is not null) execute function oyun.baglanti_engel_trg('sahip','ad')$t$;
  end if;
  if to_regprocedure('oyun.gozalti_yazi_engel_trg()') is not null then execute $t$create or replace trigger gozalti_yazi_engel before insert on oyun.po_seyirci for each row execute function oyun.gozalti_yazi_engel_trg('user_id')$t$; end if;
  if to_regprocedure('oyun.tg_mod_ifsa()') is not null then
    execute $t$create or replace trigger mod_ifsa before insert on oyun.po_seyirci for each row execute function oyun.tg_mod_ifsa()$t$;
    execute $t$create or replace trigger mod_ifsa before insert on oyun.po_is for each row when (new.metin is not null and not new.oto and new.user_id is not null) execute function oyun.tg_mod_ifsa()$t$;
  end if;
end $g$;
insert into oyun.po_havuz(tur, metin)
select 'manset', unnest(array['Belediye başkanı açılışta kurdeleyi bulamadı','Meclis kantininde çay krizi üçüncü gününde','Miting otobüsü yanlış ile gitti, kimse fark etmedi','Bakan heykelin açılışında heykel sanıldı','Seçim anketini kedi kazandı','Muhtar adayı köyü bulamadı','Kürsüye çıkan milletvekili ne diyeceğini unuttu, alkış aldı','Vali asansörde kaldı, ili oradan yönetti','Oy pusulası o kadar uzundu ki halı sanıldı','Martı, basın toplantısında simidi kaptı','Sandık başkanı sandığın içinde uyudu','Kaçan koyun trafiği yönetmeye başladı','Bakanlık binası ters yapıldı, kimse itiraz etmedi','Dev karpuz belediye meclisine üye oldu','Penguenler yaz tatili için kıyıya indi','Uzaylılar önce turşu tarifini istedi','Müzedeki dinozor seçmen kaydı yaptırdı','Türk kahvesi falında seçim sonucu çıktı','Kayıp şemsiyeler kendi partisini kurdu','Tavuk, yumurtayı kimin yaptığını açıkladı','Hava durumu sunucusu yağmura yakalandı','Köprü açılışında köprüyü unuttular','Muhalefet lideri salıncaktan inmiyor','Dönerci dönmekten vazgeçti','Balıkçının ağına piyano takıldı','Robot garson bahşiş istedi','Dede torununa bilgisayarı değil sobayı kurdurdu','Kaplumbağa maratonu kazandı, hakem uyuyordu','Kar yağınca kardan adam işe gitti','Astronot uzayda anahtarını unuttu','Fil, porselen dükkânına müdür oldu','Tren gelmeyince yolcular trene gitti']) on conflict do nothing;
insert into oyun.po_havuz(tur, metin)
select 'tahmin', unnest(array['Ressam tatilde, kâğıt kendi kendine çizmiş','Bunu çizen de bilmiyor, bakan da','Soyut sanat sergisinde büyük kavga','Yağmurda ıslanan resim müzeye kaldırıldı','Uzmanlar bu çizime üç gündür bakıyor','Kalem bitti, ressam bitmedi','Çöp adam milletvekili adayı oldu','Bu resmin tersi daha güzelmiş']) on conflict do nothing;
insert into oyun.po_havuz(tur, metin)
select 'soru', unnest(array['Ülkemizi ziyaretinizin amacı nedir?','İki ülke arasındaki en büyük sorun sizce ne?','Ekonomiyi düzeltmek için planınız nedir?','Yemeklerimizi nasıl buldunuz?','Seçimlerde neden yalnız siz aday oldunuz?','Halkınıza bir mesajınız var mı?','Sınırdaki keçi krizi nasıl çözülecek?','Bayrağınızdaki yıldızın anlamı nedir?','Ordunuz neden hep piknikte?','Gençlere ne tavsiye edersiniz?','Uçağınız neden üç saat geç indi?','Komşu ülkeyle neden küstünüz?','Sarayınızda kaç oda var?','En büyük başarınız nedir?','İklim krizi için ne yapıyorsunuz?','Milli sporunuz nedir?','Paranızın üstünde neden kedi resmi var?','Uzay programınız ne durumda?','Bu şapkayı nereden aldınız?','Türkiye ile hangi alanda iş birliği yapacaksınız?','Tercümanınızdan memnun musunuz?','Emekli olunca ne yapacaksınız?','Ülkenizde neden herkes bisiklete biniyor?','Dünya barışı için ilk adım ne olmalı?','Ülkenizin adı nereden geliyor?','Hediye getirdiğiniz sandıkta ne var?','Turistler ülkenize neden gelmeli?','Dün geceki sesler neydi?']) on conflict do nothing;
insert into oyun.po_havuz(tur, metin)
select 'lider', unnest(array['Uçağım yanlış yere indi, açım!','Aslında tatile geldim, kimseye söylemeyin.','Bu soruyu anlamadım ama gülümsüyorum.','Ayakkabım çok sıkıyor.','Annem ara dedi, telefonu olan var mı?','Otelde kahvaltı bitmeden bu toplantı bitsin.','Bizim ülkede bunun için bir fil var.','Konuşma metnimi kedi yedi.','Mikrofon açık mı? Açıkmış.','Ben lider değilim, liderin şoförüyüm.','Şu simitten bir tane daha alabilir miyim?','Hazineyi nereye koyduğumu unuttum.','Seçimi kura ile kazandım.','Bu şapkanın altında bir şapka daha var.','Sınırı biraz kaydırdık, fark etmişsinizdir.','Danışmanlarımın hepsi amcamın oğlu.']) on conflict do nothing;
insert into oyun.po_havuz(tur, metin)
select 'ceviri', unnest(array['Sayın lider, dostluğumuzun dağlardan yüksek olduğunu söylüyor.','Kendisi bu sofraya oturmaktan onur duyduğunu belirtti.','Sayın lider, soruyu çok beğendiğini ama cevabı beğenmediğini söylüyor.','Ülkesinde her evin önünde bir göl, her gölün önünde bir ev varmış.','Bu konuda 14 maddelik bir planı varmış, 13’ünü unutmuş.','Halkımıza selam gönderiyor ve şapkasının yıkanmasını rica ediyor.','Barış güvercinlerinin yolda olduğunu, trafiğe takıldıklarını söylüyor.','Kendisi şu an çok duygulandı, ama neden olduğunu bilmiyor.','Sayın lider, bu işin turşu suyuyla çözüleceğine inanıyor.','İki ülke arasında dev bir salıncak kurulmasını öneriyor.','Bunu babası da hep söylermiş, o da kimseye anlatamamış.','Ekonominin düzeleceğini, düzelmezse yan yatacağını söylüyor.','Kendisi bütün soruları yarın cevaplayacak, yarın da izinliymiş.','Sayın lider, bu odadaki en güzel perdeyi seçtiğini açıkladı.','Ortak tatbikat yerine ortak kahvaltı teklif ediyor.','Dün gece rüyasında bizi görmüş, çok iyiymişiz.']) on conflict do nothing;

-- 28.12.2026 (Ercan: "Uydurma postasında küfür olmasın isim olmasın bunlar yasak olsun")
--  Küfür: sohbet süzgecine ek, daha geniş liste; salon oyunlarının bütün yazılarında.
--  İsim: yalnız Manşet'te (manşet, tahmin, gazetenin adı). Yaygın kişi adları (po_isim), kamuoyunca bilinenler (gercek_kisi_adi), oyuncuların ad soyadı ve @etiket.
--  Hem ad hem kelime olanlar (deniz, umut, barış, metin, çınar…) listeye KONMAZ. Eklemek/çıkarmak: insert/delete oyun.po_isim (küçük harf, Türkçe yazım).
create table if not exists oyun.po_isim (ad text primary key check (ad ~ '^[a-zçğıöşüâîû]{3,20}$'));
alter table oyun.po_isim enable row level security; revoke all on oyun.po_isim from public, anon, authenticated;
insert into oyun.po_isim select unnest(string_to_array('ahmet ahmed mehmet mustafa ali yusuf mert ömer eren emre muhammed muhammet muhammad murat kerem burak efe enes furkan hasan kaan fatih hüseyin emirhan yasin samet batuhan kemal ibrahim alperen talha ismail taha osman yunus yağız berkay kadir abdullah halil melih semih eymen oğuzhan hamza hakan yavuz selim süleyman mahmut utku bedirhan görkem kenan mete miraç salih serhat akif serkan musa caner recep sercan yakup faruk doğukan mahir harun ertuğrul metehan eyüp buğra ferhat tarık tolga orhan bilal adem gökhan ekrem mertcan vedat sinan ercan taylan tunahan ismet cengiz ersin bekir göktuğ kazım sedat kürşad kürşat atilla attila kamil muhsin hamdi emircan rasim serdar gürkan muharrem erhan koray veysel bünyamin atakan cemal ilhan alihan rıdvan ilker oktay zeynep fehmi umutcan sergen tuğrul mikail nihat erman ensar adnan taner sezer gökmen şamil çağatay necati bahadır ihsan fuat esat fikret oğulcan tahir muzaffer bülent selahattin ishak soner hamit musab selman abdulkadir abdülkadir mevlüt emrah remzi ayhan reşat orkun cenk namık ercüment muhittin erdal tomris rıza aykut hilmi ebubekir burhan haluk ceyhun mithat tayfun sibel tahsin elif yahya zekeriya şemsettin turgut turgay cemil bahattin fevzi tuncay halit nurettin abdülkerim ayşe fatma emine hatice merve büşra esra kübra özge tuğba meryem zehra havva leyla şeyma rabia songül gülşen aylin burcu betül melike şule tuğçe ceren cansu irem dilara beyza sude ecrin azra fadime cemile idris müslüm nejat yılmaz erdoğan imamoğlu kılıçdaroğlu akşener davutoğlu demirtaş erbakan ecevit demirel inönü atatürk öcalan bahçeli özdağ perinçek tayyip bilal emine berat putin trump biden obama zelenski netanyahu hitler stalin messi ronaldo icardi osimhen mourinho tarkan ajda sezen acun',' ')) on conflict do nothing;
delete from oyun.po_isim where ad in ('yılmaz','bahçeli');   -- "yılmaz savaşçı", "bahçeli ev" yazılabilsin
create or replace function oyun.po_kufur(p text) returns boolean language sql immutable set search_path = '' as $f$
  with a as (select regexp_replace(translate(lower(translate(coalesce(p, ''), 'Iİ', 'ıi')), '013457@$', 'oıeastas'), '\m([a-zçğıöşü])[ .,_*-]+(?=[a-zçğıöşü]\M)', '\1', 'g') t)
  select t ~ '\m(?:piç(?:ler|lik|in|i|e|leri)?|sik|siki|sikik|sikko|sikti(?:r|m|n|k|ler)?|siktir[a-zçğıöşü]*|sikiş[a-zçğıöşü]*|aq|amk|mk|oç|oc|amcık[a-zçğıöşü]*|amına|amını|amina|amcik[a-zçğıöşü]*|ananı|ananızı|anani|götüne|götünü|götveren|göt|yarra[kğ][a-zçğıöşü]*|yarak|taşak[a-zçğıöşü]*|taşşak[a-zçğıöşü]*|orospu[a-zçğıöşü]*|fahişe[a-zçğıöşü]*|kahpe[a-zçğıöşü]*|kaltak[a-zçğıöşü]*|sürtük[a-zçğıöşü]*|pezeven[kg][a-zçğıöşü]*|gavat[a-zçğıöşü]*|ibne[a-zçğıöşü]*|top[oö]ş|puşt[a-zçğıöşü]*|yavşa[kğ][a-zçğıöşü]*|şerefsiz[a-zçğıöşü]*|namussuz[a-zçğıöşü]*|haysiyetsiz[a-zçğıöşü]*|salak[a-zçğıöşü]*|aptal[a-zçğıöşü]*|gerizeka[a-zçğıöşü]*|embesil[a-zçğıöşü]*|dangala[kğ][a-zçğıöşü]*|ahma[kğ][a-zçğıöşü]*|dalyara[kğ][a-zçğıöşü]*|bok|boku|boka|boktan|sıç(?:tı|tım|ayım|arım|mak|tın)|osur[a-zçğıöşü]*|döl|porno[a-zçğıöşü]*|seks[a-zçğıöşü]*|meme(?:ler|leri|si)|fuck[a-z]*|shit|bitch)\M|geri zekal|it oğlu|it herif|köpek oğlu|eşşo[gğ]lu|eşek oğlu|ana avrat|ananı sik|ağzına sıç' from a $f$;
create or replace function oyun.po_isimli(p text) returns boolean language plpgsql stable set search_path = '' as $f$
declare t text := regexp_replace(lower(translate(coalesce(p, ''), 'Iİ', 'ıi')), '\m([a-zçğıöşü])[ .,_*-]+(?=[a-zçğıöşü]\M)', '\1', 'g'); b boolean; duz text;
begin
  if t ~ '@[[:alnum:]_]' then return true; end if;
  -- tek tek kelimeler: ad, eki kesmesiz yazılmış ad (Mehmete, Ayşenin), Türkçe harfsiz yazılmış ad (omer)
  if exists (select 1 from regexp_split_to_table(t, '[^a-zçğıöşüâîû]+') w join oyun.po_isim i on left(w, 2) = left(i.ad, 2) or translate(left(w, 2), 'çğıöşü', 'cgiosu') = translate(left(i.ad, 2), 'çğıöşü', 'cgiosu')
      where length(w) >= 3 and (w = i.ad or (w = translate(i.ad, 'çğıöşü', 'cgiosu')) or (left(w, length(i.ad)) = i.ad and substr(w, length(i.ad) + 1) ~ (case when right(i.ad, 1) ~ '[aeıioöuü]' then '^(n[ıiuü]n|y[ıiuüae]|[dt][ae]n?|yl[ae]|gil(ler)?|c[ıiuü][mk])$' else '^([ıiuüae]|[ıiuü]n|[dt][ae]n?|l[ae]|gil(ler)?|c[ıiuü][mk])$' end)))) then return true; end if;
  if to_regprocedure('oyun.gercek_kisi_adi(text)') is not null then execute 'select oyun.gercek_kisi_adi($1)' into b using p; if b then return true; end if; end if;
  duz := ' ' || btrim(regexp_replace(t, '[^a-zçğıöşüâîû0-9]+', ' ', 'g')) || ' ';
  return position(' ' in btrim(duz)) > 0 and exists (select 1 from oyun.profiller q where length(q.ad_soyad) >= 7 and position(' ' in btrim(q.ad_soyad)) > 0 and position(' ' || regexp_replace(btrim(lower(translate(q.ad_soyad, 'Iİ', 'ıi'))), '\s+', ' ', 'g') || ' ' in duz) > 0);
end $f$;
create or replace function oyun.po_yazi(p text, p_sinir int, p_isim boolean) returns text language plpgsql set search_path = '' as $f$
declare m text := oyun.metin_temizle(p, p_sinir);
begin
  if oyun.po_kufur(m) then raise exception 'Küfür ve hakaret yasak. Başka türlü yaz.'; end if;
  if p_isim and oyun.po_isimli(m) then raise exception 'Uydurma Postası''nda kişi adı yasak. “Bir belediye başkanı” ya da “komşu teyze” gibi yaz.'; end if;
  return m;
end $f$;
revoke all on function oyun.po_kufur(text), oyun.po_isimli(text), oyun.po_yazi(text,int,boolean) from public, anon, authenticated;

-- ---------------------------------------------------------------- YARDIMCILAR
create or replace function oyun.po_havuzdan(p_tur text, p_disi text[] default '{}') returns text language sql volatile set search_path = '' as $f$
  select metin from oyun.po_havuz where tur = p_tur order by metin = any(p_disi), random() limit 1 $f$;
-- Türkçe sözü uydurma dile çevirir (aynı söz hep aynı sese döner)
create or replace function oyun.po_uydurca(p text) returns text language plpgsql immutable set search_path = '' as $f$
declare hc text[] := array['bro','vuş','ka','dela','mir','zog','ti','plo','ra','noş','gu','lin','şka','vo']; w text; k text; o text; r text := ''; h bigint; i int; n int;
begin
  foreach w in array regexp_split_to_array(btrim(coalesce(p, '')), '\s+') loop
    k := lower(translate(w, 'Iİ', 'ıi')); h := 7; for i in 1..char_length(k) loop h := (h * 31 + ascii(substr(k, i, 1))) % 4294967296; end loop;
    n := case when char_length(w) > 7 then 3 when char_length(w) > 3 then 2 else 1 end; o := '';
    for i in 1..n loop o := o || hc[(h % 14)::int + 1]; h := (h * 17 + 5) % 4294967296; end loop;
    if w ~ '^[A-ZÇĞİÖŞÜ]' then o := upper(replace(substr(o, 1, 1), 'i', 'İ')) || substr(o, 2); end if;
    r := r || case when r = '' then '' else ' ' end || o || coalesce(substring(w from '[.,!?…]+$'), '');
  end loop;
  return r;
end $f$;
create or replace function oyun.po_ulke(p_koltuk int) returns text language sql immutable set search_path = '' as $f$
  select (array['Brogonya','Zurnistan','Lapetya','Kukulya','Mırmırya','Topatanya','Gıdıklanya','Sallanya'])[p_koltuk % 8 + 1] $f$;
create or replace function oyun.po_sinyal(p_oda bigint, p_salon boolean) returns void language plpgsql set search_path = '' as $f$
begin perform oyun.canli_sinyal('yayin:po:' || p_oda); if p_salon then perform oyun.canli_sinyal('yayin:kht:salon'); end if; end $f$;
create or replace function oyun.po_kisi(q oyun.po_uye) returns jsonb language sql stable set search_path = '' as $f$
  select case when q.bot is not null then jsonb_build_object('ad', q.bot, 'bot', true) else oyun.kht_kisi(q.user_id) end $f$;
create or replace function oyun.salon_mesgul(u uuid) returns boolean language sql stable set search_path = '' as $f$
  select exists (select 1 from oyun.kht_masa q where q.durum = 'oyunda' and u in (q.a, q.b)) or exists (select 1 from oyun.po_uye y join oyun.po_oda o on o.id = y.oda_id where y.user_id = u and y.acik and o.durum = 'oyunda') $f$;
create or replace function oyun.po_bakar(o oyun.po_oda, u uuid) returns boolean language sql stable set search_path = '' as $f$
  select o.izlenir or exists (select 1 from oyun.po_uye where oda_id = o.id and user_id = u) or exists (select 1 from oyun.po_davet where oda_id = o.id and user_id = u) $f$;
-- Beklenen oyuncular: koltuğunda ve uyanık olan gerçek oyuncular
create or replace function oyun.po_uyanik(p_oda bigint) returns int language sql stable set search_path = '' as $f$
  select count(*)::int from oyun.po_uye where oda_id = p_oda and user_id is not null and acik and not uyur $f$;
create or replace function oyun.po_n(p_oda bigint) returns int language sql stable set search_path = '' as $f$ select count(*)::int from oyun.po_uye where oda_id = p_oda $f$;
-- Bu aşamada kim ne yapacak: (tur, adim) işi; null = beklenmiyor
create or replace function oyun.po_isi(o oyun.po_oda, p_koltuk int) returns int[] language plpgsql stable set search_path = '' as $f$
declare n int;
begin
  if o.durum <> 'oyunda' then return null; end if;
  if o.asama = 'adim' then n := oyun.po_n(o.id); return array[((p_koltuk - o.adim) % n + n) % n, o.adim]; end if;
  if o.asama = 'lider' and p_koltuk = (o.veri ->> 'lider')::int then return array[o.tur, 0]; end if;
  if o.asama = 'cevir' and p_koltuk <> (o.veri ->> 'lider')::int then return array[o.tur, 1]; end if;
  if o.asama = 'oyla' and exists (select 1 from oyun.po_is where oda_id = o.id and tur = o.tur and adim = 1 and koltuk <> p_koltuk) then return array[o.tur, 2]; end if;
  return null;
end $f$;
create or replace function oyun.po_hazir(o oyun.po_oda, p_koltuk int) returns boolean language sql stable set search_path = '' as $f$
  select exists (select 1 from oyun.po_is q where q.oda_id = o.id and q.koltuk = p_koltuk and q.tur = (oyun.po_isi(o, p_koltuk))[1] and q.adim = (oyun.po_isi(o, p_koltuk))[2]) $f$;
create or replace function oyun.po_asama(o oyun.po_oda, p_asama text, p_sure text) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare s oyun.po_ayar;
begin select * into s from oyun.po_ayar where id; o.asama := p_asama; o.sn := (s.sure ->> p_sure)::int * case when p_asama = 'goster' then o.adim_s else 1 end + case when p_asama = 'goster' then 8 else 0 end; o.son_at := clock_timestamp() + make_interval(secs => o.sn + s.pay_sn); o.rev := o.rev + 1; return o; end $f$;

-- Tercüman: yeni tur
create or replace function oyun.po_tur_ac(o oyun.po_oda) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare l int := (o.veri -> 'sira' ->> o.tur)::int; q oyun.po_uye; sr text; eski text[] := array(select jsonb_array_elements_text(coalesce(o.veri -> 'sorular', '[]')));
begin
  sr := oyun.po_havuzdan('soru', eski); o.veri := o.veri || jsonb_build_object('lider', l, 'soru', sr, 'sorular', to_jsonb(eski || sr)); o.adim := 0;
  select * into q from oyun.po_uye where oda_id = o.id and koltuk = l;
  o := oyun.po_asama(o, 'lider', 'lider');
  if q.bot is not null or not q.acik or q.uyur then
    insert into oyun.po_is(oda_id, tur, adim, koltuk, user_id, metin, ek, oto) values (o.id, o.tur, 0, l, q.user_id, oyun.po_havuzdan('lider', array(select metin from oyun.po_is where oda_id = o.id and adim = 0)), (array['Gururlu','Öfkeli','Ağlamaklı','Neşeli'])[1 + floor(random() * 4)::int], true) on conflict do nothing;
    return oyun.po_cevir_ac(o);
  end if;
  return o;
end $f$;
create or replace function oyun.po_cevir_ac(o oyun.po_oda) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare q record;
begin
  o.adim := 1;
  for q in select koltuk from oyun.po_uye where oda_id = o.id and bot is not null and koltuk <> (o.veri ->> 'lider')::int loop
    insert into oyun.po_is(oda_id, tur, adim, koltuk, metin, oto) values (o.id, o.tur, 1, q.koltuk, oyun.po_havuzdan('ceviri', array(select metin from oyun.po_is where oda_id = o.id and adim = 1)), true) on conflict do nothing;
  end loop;
  return oyun.po_asama(o, 'cevir', 'cevir');
end $f$;
create or replace function oyun.po_bitir(o oyun.po_oda) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
begin
  o.durum := 'bitti'; o.asama := 'son'; o.son_at := null; o.bitis := clock_timestamp(); o.rev := o.rev + 1;
  update oyun.po_uye set acik = false where oda_id = o.id; return o;
end $f$;
-- Aşamayı bitirir, eksikleri doldurur, sonrakini açar. Çağıran odayı kilitlemiş olmalı.
create or replace function oyun.po_gec(o oyun.po_oda) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare n int := oyun.po_n(o.id); q record; i int[]; v_sur boolean := o.son_at <= clock_timestamp(); s int;
begin
  if o.durum <> 'oyunda' then return o; end if;
  -- süresi dolan: bir kez sayılır, ikinci üst üste dolmada uykuya geçer
  if v_sur and o.asama in ('adim','lider','cevir','oyla') then
    for q in select * from oyun.po_uye where oda_id = o.id and user_id is not null and acik and not uyur loop
      if oyun.po_isi(o, q.koltuk) is not null and not oyun.po_hazir(o, q.koltuk) then update oyun.po_uye set ih = ih + 1, uyur = (ih + 1 >= 2) where oda_id = o.id and koltuk = q.koltuk; end if;
    end loop;
  end if;
  if not exists (select 1 from oyun.po_uye where oda_id = o.id and user_id is not null and acik) then o.durum := 'iptal'; o.asama := 'son'; o.son_at := null; o.bitis := clock_timestamp(); o.rev := o.rev + 1; update oyun.po_uye set acik = false where oda_id = o.id; return o; end if;
  if o.asama = 'adim' then
    for q in select * from oyun.po_uye where oda_id = o.id loop
      i := oyun.po_isi(o, q.koltuk);
      insert into oyun.po_is(oda_id, tur, adim, koltuk, user_id, metin, cizim, oto) values (o.id, i[1], i[2], q.koltuk, q.user_id,
        case when o.adim % 2 = 0 then oyun.po_havuzdan(case when o.adim = 0 then 'manset' else 'tahmin' end, array(select metin from oyun.po_is where oda_id = o.id and metin is not null)) end, case when o.adim % 2 = 1 then '' end, true) on conflict do nothing;
    end loop;
    if o.adim + 1 < o.adim_s and oyun.po_uyanik(o.id) >= 2 then o.adim := o.adim + 1; return oyun.po_asama(o, 'adim', case when o.adim % 2 = 1 then 'ciz' else 'tahmin' end); end if;
    o.adim_s := o.adim + 1; o.tur := 0; o.tur_s := n; return oyun.po_asama(o, 'goster', 'goster');
  elsif o.asama = 'goster' then
    if o.tur + 1 < o.tur_s then o.tur := o.tur + 1; return oyun.po_asama(o, 'goster', 'goster'); end if;
    return oyun.po_bitir(o);
  elsif o.asama = 'lider' then
    insert into oyun.po_is(oda_id, tur, adim, koltuk, user_id, metin, ek, oto) select o.id, o.tur, 0, koltuk, user_id, oyun.po_havuzdan('lider', array(select metin from oyun.po_is where oda_id = o.id and adim = 0)), 'Gururlu', true from oyun.po_uye where oda_id = o.id and koltuk = (o.veri ->> 'lider')::int on conflict do nothing;
    return oyun.po_cevir_ac(o);
  elsif o.asama = 'cevir' then
    -- tek çeviri kalırsa oylama anlamsız olur: bilgisayar bir çeviri ekler (yazmayanların yerine, birine)
    if (select count(*) from oyun.po_is where oda_id = o.id and tur = o.tur and adim = 1) < 2 then
      insert into oyun.po_is(oda_id, tur, adim, koltuk, user_id, metin, oto) select o.id, o.tur, 1, y.koltuk, y.user_id, oyun.po_havuzdan('ceviri', array(select metin from oyun.po_is where oda_id = o.id and adim = 1)), true
        from oyun.po_uye y where y.oda_id = o.id and y.koltuk <> (o.veri ->> 'lider')::int and not exists (select 1 from oyun.po_is x where x.oda_id = o.id and x.tur = o.tur and x.adim = 1 and x.koltuk = y.koltuk) order by y.koltuk limit 2 on conflict do nothing;
    end if;
    o.adim := 2;
    for q in select koltuk from oyun.po_uye where oda_id = o.id and bot is not null loop
      insert into oyun.po_is(oda_id, tur, adim, koltuk, hedef, oto) select o.id, o.tur, 2, q.koltuk, x.koltuk, true from oyun.po_is x where x.oda_id = o.id and x.tur = o.tur and x.adim = 1 and x.koltuk <> q.koltuk order by x.oto, random() limit 1 on conflict do nothing;
    end loop;
    return oyun.po_asama(o, 'oyla', 'oyla');
  elsif o.asama = 'oyla' then
    -- her oy 1 puan, liderin oyu 2; seyircilerin en çok seçtiği 1 puan daha alır
    update oyun.po_uye y set puan = y.puan + z.p from (select hedef, sum(case when koltuk = (o.veri ->> 'lider')::int then 2 else 1 end) p from oyun.po_is where oda_id = o.id and tur = o.tur and adim = 2 and hedef is not null group by hedef) z where y.oda_id = o.id and y.koltuk = z.hedef;
    select hedef into s from oyun.po_oy where oda_id = o.id and tur = o.tur and adim = 2 group by hedef order by count(*) desc, hedef limit 1;
    if s is not null then update oyun.po_uye set puan = puan + 1 where oda_id = o.id and koltuk = s; o.veri := o.veri || jsonb_build_object('halk', s); else o.veri := o.veri - 'halk'; end if;
    return oyun.po_asama(o, 'sonuc', 'sonuc');
  elsif o.asama = 'sonuc' then
    if o.tur + 1 < o.tur_s then o.tur := o.tur + 1; return oyun.po_tur_ac(o); end if;
    return oyun.po_bitir(o);
  end if;
  return o;
end $f$;
create or replace function oyun.po_kaydet(o oyun.po_oda) returns void language sql volatile set search_path = '' as $f$
  update oyun.po_oda set sahip = o.sahip, durum = o.durum, asama = o.asama, adim = o.adim, adim_s = o.adim_s, tur = o.tur, tur_s = o.tur_s, son_at = o.son_at, sn = o.sn, rev = o.rev, veri = o.veri, baslama = o.baslama, bitis = o.bitis, gorulme = o.gorulme where id = o.id $f$;
-- Bu aşamada işini bitirmesi beklenen uyanık gerçek oyuncu kaldı mı
create or replace function oyun.po_beklenen(o oyun.po_oda) returns boolean language sql stable set search_path = '' as $f$
  select exists (select 1 from oyun.po_uye y where y.oda_id = o.id and y.user_id is not null and y.acik and not y.uyur and oyun.po_isi(o, y.koltuk) is not null and not oyun.po_hazir(o, y.koltuk)) $f$;
create or replace function oyun.po_ilerle(o oyun.po_oda) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare d text := o.durum; k int;
begin
  -- kimsenin beklenmediği aşama (örnek: yalnız bilgisayarlar çeviriyor) hemen geçilir; herkes uykudaysa süre işler
  for k in 1..6 loop o := oyun.po_gec(o); exit when o.asama not in ('adim','lider','cevir','oyla') or oyun.po_uyanik(o.id) = 0 or oyun.po_beklenen(o); end loop;
  perform oyun.po_kaydet(o); perform oyun.po_sinyal(o.id, o.durum <> d); return o;
end $f$;
create or replace function oyun.po_sure(p_oda bigint) returns void language plpgsql volatile set search_path = '' as $f$
declare o oyun.po_oda;
begin select * into o from oyun.po_oda where id = p_oda for update; if o.durum = 'oyunda' and o.son_at < clock_timestamp() then perform oyun.po_ilerle(o); end if; end $f$;
-- Beklenen herkes bitirdiyse aşama hemen geçer
create or replace function oyun.po_yokla(o oyun.po_oda) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
begin
  if o.asama in ('adim','lider','cevir','oyla') and oyun.po_uyanik(o.id) > 0 and not oyun.po_beklenen(o) then return oyun.po_ilerle(o); end if;
  perform oyun.po_sinyal(o.id, false); return o;
end $f$;

-- ---------------------------------------------------------------- EKRANA GİDEN
create or replace function oyun.po_sayfalar(p_oda bigint, p_z int, u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select coalesce(jsonb_agg(jsonb_build_object('a', q.adim, 'kim', oyun.po_kisi(y), 'm', case when q.gizli then 'Bu yazı gizlendi' else q.metin end, 'c', q.cizim, 'oto', q.oto, 'b', (select count(*) from oyun.po_oy v where v.oda_id = q.oda_id and v.tur = q.tur and v.adim = q.adim), 'bb', exists (select 1 from oyun.po_oy v where v.oda_id = q.oda_id and v.tur = q.tur and v.adim = q.adim and v.user_id = u)) order by q.adim), '[]'::jsonb)
    from oyun.po_is q join oyun.po_uye y on y.oda_id = q.oda_id and y.koltuk = q.koltuk where q.oda_id = p_oda and q.tur = p_z $f$;
-- Çeviriler oylamada adsızdır: i = karıştırılmış sıra
create or replace function oyun.po_ceviriler(p_oda bigint, p_tur int) returns table(i int, koltuk smallint, metin text) language sql stable set search_path = '' as $f$
  select (row_number() over (order by md5(q.oda_id || ':' || q.tur || ':' || q.koltuk)))::int, q.koltuk, case when q.gizli then 'Bu yazı gizlendi' else q.metin end from oyun.po_is q where q.oda_id = p_oda and q.tur = p_tur and q.adim = 1 $f$;
create or replace function oyun.po_json(o oyun.po_oda, u uuid) returns jsonb language plpgsql stable set search_path = '' as $f$
declare b oyun.po_uye; j jsonb; s oyun.po_ayar; i int[]; l oyun.po_is; n int; x jsonb; v_gor boolean; v_lider int := (o.veri ->> 'lider')::int;
begin
  select * into s from oyun.po_ayar where id; select * into b from oyun.po_uye where oda_id = o.id and user_id = u and (acik or o.durum <> 'oyunda');   -- masadan kalkan, seyirci gibi görür
  j := jsonb_build_object('id', o.id, 'oyun', o.oyun, 'ad', o.ad, 'davetli', o.davetli, 'izlenir', o.izlenir, 'durum', o.durum, 'asama', o.asama, 'adim', o.adim, 'adimS', o.adim_s, 'tur', o.tur, 'turS', o.tur_s, 'rev', o.rev, 'sn', o.sn, 'tepki', to_jsonb(o.tepki),
    'kalan', case when o.son_at is not null then round((extract(epoch from o.son_at - clock_timestamp()) - s.pay_sn)::numeric, 1) end, 'enAz', s.en_az, 'enCok', s.en_cok, 'ben', b.koltuk, 'sahibim', o.sahip is not distinct from u, 'gorevli', case when b.koltuk is null or o.durum = 'bitti' then (select oyun.dvr_gorevli(p) from oyun.profiller p where p.id = u) end,
    'baslatir', o.durum = 'bekliyor' and b.koltuk is not null and (o.sahip = u or not exists (select 1 from oyun.po_uye y where y.oda_id = o.id and y.user_id = o.sahip and y.son > clock_timestamp() - interval '60 seconds')),
    'sonraki', case when o.durum = 'bitti' then (select jsonb_build_object('id', q.id, 'n', (select count(*) from oyun.po_uye y where y.oda_id = q.id), 'kim', oyun.kht_kisi(q.sahip)) from oyun.po_oda q where q.id = (o.veri ->> 'sonraki')::bigint and q.durum = 'bekliyor') end,
    'uyeler', (select jsonb_agg(oyun.po_kisi(y) || jsonb_build_object('k', y.koltuk, 'puan', y.puan, 'sahip', y.user_id is not null and y.user_id = o.sahip, 'yok', y.user_id is not null and o.durum = 'oyunda' and (y.uyur or not y.acik), 'is', oyun.po_isi(o, y.koltuk) is not null, 'hazir', y.bot is not null or oyun.po_hazir(o, y.koltuk)) order by y.koltuk) from oyun.po_uye y where y.oda_id = o.id),
    'izleyen', (select count(*) from oyun.po_izle z where z.oda_id = o.id and z.son > clock_timestamp() - interval '100 seconds'),
    'cagrilan', case when o.sahip = u and o.durum = 'bekliyor' then coalesce((select jsonb_agg(oyun.kht_kisi(d.user_id) || jsonb_build_object('red', d.red) order by d.zaman) from oyun.po_davet d where d.oda_id = o.id and not exists (select 1 from oyun.po_uye y where y.oda_id = o.id and y.user_id = d.user_id)), '[]'::jsonb) end,
    'seyirci', case when o.durum = 'bitti' or b.koltuk is null then coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'kad', p.kad, 'ad', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad), 'm', q.metin) order by q.id) from (select * from oyun.po_seyirci k where k.oda_id = o.id and not k.gizli and not oyun.engelli(u, k.user_id) order by k.id desc limit 30) q join oyun.profiller p on p.id = q.user_id), '[]'::jsonb) end);
  if o.durum not in ('oyunda','bitti') then return j; end if;
  if b.koltuk is not null then i := oyun.po_isi(o, b.koltuk); end if;
  if o.oyun = 'manset' then
    if o.asama = 'adim' then
      if i is not null then
        select * into l from oyun.po_is where oda_id = o.id and tur = i[1] and adim = i[2] - 1;
        j := j || jsonb_build_object('is', jsonb_build_object('z', i[1], 'm', case when l.gizli then 'Bu yazı gizlendi' else l.metin end, 'c', l.cizim, 'kim', (select oyun.po_kisi(y) from oyun.po_uye y where y.oda_id = o.id and y.koltuk = l.koltuk), 'bitti', oyun.po_hazir(o, b.koltuk)));
      else
        -- seyirci: gazetelerin şu ana kadarki hâli (çizimler po_gazete ile istenir)
        j := j || jsonb_build_object('gazeteler', (select jsonb_agg(jsonb_build_object('z', g, 'n', (select count(*) from oyun.po_is where oda_id = o.id and tur = g), 'm', (select metin from oyun.po_is where oda_id = o.id and tur = g and adim = 0 and not gizli)) order by g) from generate_series(0, oyun.po_n(o.id) - 1) g));
      end if;
    elsif o.asama = 'goster' then j := j || jsonb_build_object('sayfalar', oyun.po_sayfalar(o.id, o.tur, u));
    elsif o.asama = 'son' then
      select jsonb_build_object('z', q.tur, 'a', q.adim, 'n', count(*)) into x from oyun.po_oy q where q.oda_id = o.id group by q.tur, q.adim order by count(*) desc, q.adim desc, q.tur limit 1;
      j := j || jsonb_build_object('enIyi', x);
    end if;
  else
    v_gor := b.koltuk is null or b.koltuk = v_lider or o.asama = 'sonuc';
    j := j || jsonb_build_object('lider', v_lider, 'ulke', oyun.po_ulke(v_lider), 'soru', o.veri ->> 'soru', 'gazeteci', (select oyun.po_kisi(y) from oyun.po_uye y where y.oda_id = o.id and y.koltuk = (v_lider + 1) % oyun.po_n(o.id)));
    if o.asama in ('cevir','oyla','sonuc') then
      select * into l from oyun.po_is where oda_id = o.id and tur = o.tur and adim = 0;
      j := j || jsonb_build_object('laf', oyun.po_uydurca(l.metin), 'duygu', l.ek, 'gercek', case when v_gor then case when l.gizli then 'Bu yazı gizlendi' else l.metin end end);
    end if;
    if o.asama in ('lider','cevir') and i is not null then j := j || jsonb_build_object('bitti', oyun.po_hazir(o, b.koltuk), 'benim', (select metin from oyun.po_is where oda_id = o.id and tur = o.tur and adim = i[2] and koltuk = b.koltuk)); end if;
    if o.asama = 'cevir' and b.koltuk is null then j := j || jsonb_build_object('gelen', (select count(*) from oyun.po_is where oda_id = o.id and tur = o.tur and adim = 1)); end if;
    if o.asama = 'oyla' then
      j := j || jsonb_build_object('ceviriler', (select jsonb_agg(jsonb_build_object('i', c.i, 'm', c.metin, 'ben', c.koltuk is not distinct from b.koltuk) order by c.i) from oyun.po_ceviriler(o.id, o.tur) c),
        'oyum', case when b.koltuk is not null then (select c.i from oyun.po_ceviriler(o.id, o.tur) c join oyun.po_is q on q.oda_id = o.id and q.tur = o.tur and q.adim = 2 and q.koltuk = b.koltuk and q.hedef = c.koltuk) else (select c.i from oyun.po_ceviriler(o.id, o.tur) c join oyun.po_oy q on q.oda_id = o.id and q.tur = o.tur and q.adim = 2 and q.user_id = u and q.hedef = c.koltuk) end);
    elsif o.asama = 'sonuc' then
      j := j || jsonb_build_object('halk', o.veri -> 'halk', 'ceviriler', (select jsonb_agg(jsonb_build_object('i', c.i, 'm', c.metin, 'k', c.koltuk, 'p', (select coalesce(sum(case when q.koltuk = v_lider then 2 else 1 end), 0) from oyun.po_is q where q.oda_id = o.id and q.tur = o.tur and q.adim = 2 and q.hedef = c.koltuk) + case when c.koltuk = (o.veri ->> 'halk')::int then 1 else 0 end) order by c.i) from oyun.po_ceviriler(o.id, o.tur) c),
        'siradaki', case when o.tur + 1 < o.tur_s then (select oyun.po_kisi(y) || jsonb_build_object('ulke', oyun.po_ulke(y.koltuk)) from oyun.po_uye y where y.oda_id = o.id and y.koltuk = (o.veri -> 'sira' ->> (o.tur + 1))::int) end);
    elsif o.asama = 'son' then
      select jsonb_build_object('m', z.metin, 'kim', oyun.po_kisi(y), 'laf', oyun.po_uydurca(g.metin), 'gercek', g.metin, 'ulke', oyun.po_ulke(g.koltuk)) into x
        from (select q.tur, q.hedef, count(*) n from oyun.po_is q where q.oda_id = o.id and q.adim = 2 and q.hedef is not null group by 1, 2 order by n desc, q.tur limit 1) t
        join oyun.po_is z on z.oda_id = o.id and z.tur = t.tur and z.adim = 1 and z.koltuk = t.hedef and not z.gizli join oyun.po_is g on g.oda_id = o.id and g.tur = t.tur and g.adim = 0 and not g.gizli join oyun.po_uye y on y.oda_id = o.id and y.koltuk = t.hedef;
      j := j || jsonb_build_object('enIyi', x);
    end if;
  end if;
  return j;
end $f$;
create or replace function oyun.salon_sayilar() returns jsonb language sql stable set search_path = '' as $f$
  select jsonb_build_object('duvar', oyun.dvr_say_izleyen()) || coalesce((select jsonb_object_agg(oyun, n) from (select o.oyun, count(*) n from oyun.po_oda o join oyun.po_uye y on y.oda_id = o.id and y.user_id is not null and y.acik where o.durum in ('bekliyor','oyunda') group by o.oyun) q), '{}'::jsonb) $f$;
-- Lobide görünen oyunlar: Manşet ve Tercüman yalnız ekranı tanıyan (min_surum ve üstü) telefona açılır; kapalıyken yalnız deneme listesi görür. Duvarın kuralı aynen korunur.
create or replace function oyun.salon_oyunlar(u uuid) returns text[] language sql stable set search_path = '' as $f$
  select array(select x from unnest(s.oyunlar) x where x not in ('duvar','manset','tercuman')) || case when oyun.dvr_gorur(u) and oyun.istemci_en_az(u, a.min_surum) then '{duvar}'::text[] else '{}'::text[] end
      || case when oyun.istemci_en_az(u, y.min_surum) then array(select x from unnest('{manset,tercuman}'::text[]) x where x = any(s.oyunlar) or exists (select 1 from oyun.kht_deneme where user_id = u)) else '{}'::text[] end
    from oyun.kht_ayar s, oyun.dvr_ayar a, oyun.po_ayar y where s.id and a.id and y.id $f$;
create or replace function oyun.salon_ek(u uuid) returns jsonb language sql stable set search_path = '' as $f$
  select case when not oyun.salon_oyunlar(u) && '{manset,tercuman}'::text[] then '{}'::jsonb else jsonb_build_object('parti', jsonb_build_object('enAz', (select en_az from oyun.po_ayar where id), 'enCok', (select en_cok from oyun.po_ayar where id), 'gorevli', (select oyun.dvr_gorevli(p) from oyun.profiller p where p.id = u),
    'masam', (select jsonb_build_object('id', o.id, 'oyun', o.oyun, 'durum', o.durum) from oyun.po_uye y join oyun.po_oda o on o.id = y.oda_id where y.user_id = u and y.acik and o.durum in ('bekliyor','oyunda') limit 1),
    'davet', coalesce((select jsonb_agg(jsonb_build_object('oda', o.id, 'oyun', o.oyun, 'ad', o.ad, 'kim', oyun.kht_kisi(d.davet_eden), 's', round(extract(epoch from clock_timestamp() - d.zaman))) order by d.zaman desc) from oyun.po_davet d join oyun.po_oda o on o.id = d.oda_id and o.durum = 'bekliyor' and o.gorulme > clock_timestamp() - interval '3 minutes' where d.user_id = u and not d.red and not exists (select 1 from oyun.po_uye y where y.oda_id = o.id and y.user_id = u)), '[]'::jsonb),
    'masalar', coalesce((select jsonb_agg(z.j order by z.b desc, z.id desc) from (select o.id, (o.durum = 'bekliyor') b, jsonb_build_object('id', o.id, 'oyun', o.oyun, 'durum', o.durum, 'ad', o.ad, 'n', (select count(*) from oyun.po_uye y where y.oda_id = o.id), 'cok', (select en_cok from oyun.po_ayar where id), 'kisiler', (select jsonb_agg(oyun.po_kisi(y) order by y.koltuk) from oyun.po_uye y where y.oda_id = o.id and y.koltuk < 3), 'izleyen', (select count(*) from oyun.po_izle i where i.oda_id = o.id and i.son > clock_timestamp() - interval '100 seconds')) j
        from oyun.po_oda o where o.durum in ('bekliyor','oyunda') and not exists (select 1 from oyun.po_uye y where y.oda_id = o.id and y.user_id = u and y.acik) and case when o.durum = 'oyunda' then o.izlenir else not o.davetli and o.gorulme > clock_timestamp() - interval '3 minutes' end order by b desc, o.id desc limit 30) z), '[]'::jsonb))) end $f$;

-- ---------------------------------------------------------------- EKRANIN ÇAĞIRDIKLARI
create or replace function oyun.po_girebilir(p oyun.profiller) returns void language plpgsql volatile set search_path = '' as $f$
declare o record;
begin
  perform pg_advisory_xact_lock(hashtextextended('po:' || p.id, 0));
  if oyun.mod_kisit_aktif(p.id, 'sustur') or coalesce(p.susturma_bitis > oyun.simdi(), false) or oyun.gozalti_aktif(p.id) is not null then raise exception 'Şu an yazı yazamadığın için bu oyunu oynayamazsın. İzleyebilirsin.'; end if;
  if exists (select 1 from oyun.kht_masa where durum = 'oyunda' and p.id in (a, b)) then raise exception 'Süren bir tavla maçın var. Önce onu bitir.'; end if;
  select q.id, q.durum into o from oyun.po_uye y join oyun.po_oda q on q.id = y.oda_id where y.user_id = p.id and y.acik limit 1;
  if o.durum = 'oyunda' then raise exception 'Süren bir oyunun var. Önce ona dön.'; elsif o.id is not null then perform oyun.po_ayril(o.id, p.id); end if;
end $f$;
-- Bekleme odasından ayrılma / oyundan çıkma
create or replace function oyun.po_ayril(p_oda bigint, u uuid) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare o oyun.po_oda; y uuid;
begin
  select * into o from oyun.po_oda where id = p_oda for update;
  if o.durum = 'bekliyor' then
    delete from oyun.po_uye where oda_id = o.id and user_id = u;
    if not exists (select 1 from oyun.po_uye where oda_id = o.id and user_id is not null) then o.durum := 'iptal'; o.bitis := clock_timestamp();
    elsif o.sahip = u then select user_id into y from oyun.po_uye where oda_id = o.id and user_id is not null order by son desc, koltuk limit 1; o.sahip := y; end if;
    o.rev := o.rev + 1; perform oyun.po_kaydet(o); perform oyun.po_sinyal(o.id, true);
  elsif o.durum = 'oyunda' then
    update oyun.po_uye set acik = false where oda_id = o.id and user_id = u and acik;
    if found then o.rev := o.rev + 1; perform oyun.po_kaydet(o); if oyun.po_uyanik(o.id) = 0 and not exists (select 1 from oyun.po_uye where oda_id = o.id and acik and user_id is not null) then o.son_at := clock_timestamp(); o := oyun.po_ilerle(o); else o := oyun.po_yokla(o); end if; end if;
  end if;
  return o;
end $f$;
create or replace function oyun.po_otur(o oyun.po_oda, u uuid) returns oyun.po_oda language plpgsql volatile set search_path = '' as $f$
declare k int; c int := (select en_cok from oyun.po_ayar where id);
begin
  select g into k from generate_series(0, c - 1) g where not exists (select 1 from oyun.po_uye where oda_id = o.id and koltuk = g) order by g limit 1;
  if k is null then select koltuk into k from oyun.po_uye where oda_id = o.id and bot is not null order by koltuk desc limit 1; if k is null then raise exception 'Bu oda doldu.'; end if; delete from oyun.po_uye where oda_id = o.id and koltuk = k; end if;
  insert into oyun.po_uye(oda_id, koltuk, user_id, son) values (o.id, k, u, clock_timestamp());
  o.rev := o.rev + 1; o.gorulme := clock_timestamp(); perform oyun.po_kaydet(o); perform oyun.po_sinyal(o.id, true); return o;
end $f$;
create or replace function oyun.po_acik(p_oyun text) returns void language plpgsql stable set search_path = '' as $f$
begin
  if p_oyun is null or p_oyun not in ('manset','tercuman') then raise exception 'Oyun bulunamadı.'; end if;
  if not p_oyun = any(oyun.salon_oyunlar((oyun.profilim()).id)) then raise exception 'Bu oyun henüz açılmadı ya da oyunun eski sürümündesin. Oyunu kapatıp yeniden aç.'; end if;
  if not (select yeni_masa from oyun.kht_ayar where id) then raise exception 'Şu an yeni masa açılamıyor. Biraz sonra yeniden dene.'; end if;
end $f$;
create or replace function public.po_oda_ac(p_oyun text, p_davetli boolean default false, p_izlenir boolean default true, p_ad text default null) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); o oyun.po_oda; t timestamptz := clock_timestamp(); v text := nullif(btrim(regexp_replace(coalesce(p_ad, ''), '\s+', ' ', 'g')), '');
begin
  perform oyun.po_acik(p_oyun); if char_length(v) > 28 then raise exception 'Oda adı en fazla 28 karakter olabilir.'; end if;
  perform oyun.po_girebilir(p); if v is not null then v := oyun.po_yazi(v, 28, p_oyun = 'manset'); end if;
  insert into oyun.po_oda(oyun, ad, davetli, izlenir, sahip, olusturma, gorulme) values (p_oyun, v, coalesce(p_davetli, false), coalesce(p_izlenir, true), p.id, t, t) returning * into o;
  o := oyun.po_otur(o, p.id); return oyun.po_json(o, p.id);
end $f$;
create or replace function public.po_katil(p_oda bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); o oyun.po_oda;
begin
  select * into o from oyun.po_oda where id = p_oda; if o.id is null then raise exception 'Oda bulunamadı.'; end if;
  if exists (select 1 from oyun.po_uye where oda_id = o.id and user_id = p.id and acik) then return oyun.po_json(o, p.id); end if;
  perform oyun.po_girebilir(p); select * into o from oyun.po_oda where id = p_oda for update;
  if o.durum <> 'bekliyor' then raise exception '%', case when o.durum = 'oyunda' then 'Bu oyun başladı. İzleyebilirsin.' else 'Bu oda kapandı.' end; end if;
  if o.davetli and not exists (select 1 from oyun.po_davet where oda_id = o.id and user_id = p.id) then raise exception 'Bu oda yalnız davetlilere açık.'; end if;
  if exists (select 1 from oyun.po_uye y where y.oda_id = o.id and y.user_id is not null and (oyun.engelli(y.user_id, p.id) or oyun.engelli(p.id, y.user_id))) then raise exception 'Bu odada engellediğin ya da seni engelleyen biri var.'; end if;
  o := oyun.po_otur(o, p.id); return oyun.po_json(o, p.id);
end $f$;
-- Biten oyundan "yeniden oyna": ilk basan odayı açar, ötekiler aynı odaya oturur
create or replace function public.po_tekrar(p_oda bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); o oyun.po_oda; q oyun.po_oda; j jsonb; t timestamptz := oyun.simdi();
begin
  perform pg_advisory_xact_lock(hashtextextended('pot:' || p_oda, 0)); select * into o from oyun.po_oda where id = p_oda;
  if o.durum is distinct from 'bitti' or not exists (select 1 from oyun.po_uye where oda_id = o.id and user_id = p.id) then raise exception 'Bu oyun henüz bitmedi.'; end if;
  select * into q from oyun.po_oda where id = (o.veri ->> 'sonraki')::bigint;
  if q.durum = 'bekliyor' then return public.po_katil(q.id); end if;
  j := public.po_oda_ac(o.oyun, o.davetli, o.izlenir, o.ad);
  insert into oyun.po_davet(oda_id, user_id, davet_eden, zaman) select (j ->> 'id')::bigint, y.user_id, p.id, t from oyun.po_uye y where y.oda_id = o.id and y.user_id is not null and y.user_id <> p.id on conflict do nothing;
  update oyun.po_oda set veri = veri || jsonb_build_object('sonraki', (j ->> 'id')::bigint), rev = rev + 1 where id = o.id; perform oyun.po_sinyal(o.id, false);
  return j;
end $f$;
create or replace function public.po_hemen(p_oyun text) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); r record;
begin
  perform oyun.po_acik(p_oyun);
  for r in select o.id from oyun.po_oda o where o.oyun = p_oyun and o.durum = 'bekliyor' and not o.davetli and o.gorulme > clock_timestamp() - interval '45 seconds' and not exists (select 1 from oyun.po_uye y where y.oda_id = o.id and y.user_id = p.id)
      and (select count(*) from oyun.po_uye y where y.oda_id = o.id and y.user_id is not null) < (select en_cok from oyun.po_ayar where id) order by (select count(*) from oyun.po_uye y where y.oda_id = o.id) desc, o.id limit 5 loop
    begin return public.po_katil(r.id); exception when raise_exception then null; end;
  end loop;
  return public.po_oda_ac(p_oyun, false, true, null);
end $f$;
create or replace function public.po_kalk(p_oda bigint) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); begin perform pg_advisory_xact_lock(hashtextextended('po:' || p.id, 0)); perform oyun.po_ayril(p_oda, p.id); end $f$;
create or replace function public.po_bot(p_oda bigint, p_ekle boolean) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); o oyun.po_oda; k int; a text;
begin
  select * into o from oyun.po_oda where id = p_oda for update;
  if o.sahip is distinct from p.id or o.durum <> 'bekliyor' then raise exception 'Bunu yalnız odayı kuran yapabilir.'; end if;
  if o.oyun <> 'tercuman' then raise exception 'Bu oyunda bilgisayar oyuncu yok, çizemiyor.'; end if;
  if p_ekle then
    select g into k from generate_series(0, (select en_cok - 1 from oyun.po_ayar where id)) g where not exists (select 1 from oyun.po_uye where oda_id = o.id and koltuk = g) order by g limit 1; if k is null then raise exception 'Bu oda doldu.'; end if;
    select b into a from unnest(array['Robot Rıfkı','Robot Nazlı','Robot Şakir','Robot Pervin','Robot Cemil','Robot Hayri','Robot Suna']) b where not exists (select 1 from oyun.po_uye where oda_id = o.id and bot = b) limit 1;
    insert into oyun.po_uye(oda_id, koltuk, bot, son) values (o.id, k, a, clock_timestamp());
  else delete from oyun.po_uye where oda_id = o.id and koltuk = (select max(koltuk) from oyun.po_uye where oda_id = o.id and bot is not null); end if;
  o.rev := o.rev + 1; perform oyun.po_kaydet(o); perform oyun.po_sinyal(o.id, true); return oyun.po_json(o, p.id);
end $f$;
create or replace function public.po_basla(p_oda bigint) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); o oyun.po_oda; n int; t timestamptz := clock_timestamp(); s oyun.po_ayar; r record;
begin
  select * into s from oyun.po_ayar where id; select * into o from oyun.po_oda where id = p_oda for update;
  if o.durum = 'oyunda' then return oyun.po_json(o, p.id); end if;
  if o.durum is distinct from 'bekliyor' or not exists (select 1 from oyun.po_uye where oda_id = o.id and user_id = p.id) then raise exception 'Bu oda kapandı.'; end if;
  if o.sahip is distinct from p.id and exists (select 1 from oyun.po_uye where oda_id = o.id and user_id = o.sahip and son > t - interval '60 seconds') then raise exception 'Oyunu odayı kuran başlatır.'; end if;
  delete from oyun.po_uye where oda_id = o.id and user_id is not null and user_id <> p.id and son < t - interval '90 seconds';
  select count(*) into n from oyun.po_uye where oda_id = o.id; if n < s.en_az then raise exception 'Başlamak için en az % oyuncu gerekir.', s.en_az; end if;
  -- koltuklar karıştırılır ve sıkıştırılır
  update oyun.po_uye y set koltuk = y.koltuk + 100, son = case when user_id = p.id then t else son end where oda_id = o.id;
  for r in select koltuk, (row_number() over (order by random()))::int - 1 k from oyun.po_uye where oda_id = o.id loop update oyun.po_uye set koltuk = r.k where oda_id = o.id and koltuk = r.koltuk; end loop;
  o.durum := 'oyunda'; o.baslama := t; o.tur := 0; o.adim := 0;
  if o.oyun = 'manset' then o.adim_s := least(5, case when n % 2 = 1 then n else n - 1 end); o.tur_s := n; o := oyun.po_asama(o, 'adim', 'yaz');
  else o.tur_s := n; o.adim_s := 3; o.veri := jsonb_build_object('sira', (select jsonb_agg(koltuk order by (bot is not null), koltuk) from oyun.po_uye where oda_id = o.id)); o := oyun.po_tur_ac(o); end if;
  perform oyun.po_kaydet(o); perform oyun.po_sinyal(o.id, true);
  for r in select user_id from oyun.po_uye where oda_id = o.id and user_id is not null and user_id <> p.id loop perform oyun.canli_sinyal('kutu:' || r.user_id); end loop;
  return oyun.po_json(o, p.id);
end $f$;
create or replace function public.po_oda(p_oda bigint, p_uyan boolean default false) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); o oyun.po_oda; t timestamptz := clock_timestamp(); y oyun.po_uye;
begin
  select * into o from oyun.po_oda where id = p_oda; if o.id is null then raise exception 'Oda bulunamadı.'; end if;
  if not oyun.po_bakar(o, p.id) and not oyun.dvr_gorevli(p) then raise exception 'Bu oda izleyiciye kapalı.'; end if;
  if o.durum = 'oyunda' and o.son_at < t then perform oyun.po_sure(o.id); select * into o from oyun.po_oda where id = p_oda; end if;
  select * into y from oyun.po_uye where oda_id = o.id and user_id = p.id;
  if y.oda_id is not null and y.acik then
    if y.uyur and (p_uyan or y.son < t - interval '40 seconds') then update oyun.po_uye set uyur = false, ih = 0, son = t where oda_id = o.id and koltuk = y.koltuk; perform oyun.po_sinyal(o.id, false);
    elsif y.son < t - interval '15 seconds' then update oyun.po_uye set son = t where oda_id = o.id and koltuk = y.koltuk; end if;
    if o.durum = 'bekliyor' and o.gorulme < t - interval '15 seconds' then update oyun.po_oda set gorulme = t where id = o.id and durum = 'bekliyor'; end if;
  elsif o.durum = 'oyunda' then insert into oyun.po_izle as z (oda_id, user_id, son) values (o.id, p.id, t) on conflict (oda_id, user_id) do update set son = excluded.son where z.son < excluded.son - interval '40 seconds'; end if;
  return oyun.po_json(o, p.id);
end $f$;
create or replace function public.po_gazete(p_oda bigint, p_z int) returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); o oyun.po_oda;
begin
  select * into o from oyun.po_oda where id = p_oda and oyun = 'manset'; if o.id is null then raise exception 'Gazete bulunamadı.'; end if;
  if not oyun.po_bakar(o, p.id) and not oyun.dvr_gorevli(p) then raise exception 'Bu oda izleyiciye kapalı.'; end if;
  -- oynayan, oyun bitmeden başka gazeteleri göremez
  if o.durum <> 'bitti' and exists (select 1 from oyun.po_uye where oda_id = o.id and user_id = p.id and acik) and not (o.asama = 'goster' and p_z <= o.tur) then raise exception 'Gazeteler oyunun sonunda açılır.'; end if;
  return oyun.po_sayfalar(o.id, p_z, p.id);
end $f$;
-- Oyuncunun işi: manşet (metin ya da çizim), liderin sözü (ek = duygu), çeviri. p_tur/p_adim eski ekrandan geç gelen gönderimi ayırır.
create or replace function public.po_gonder(p_oda bigint, p_tur int, p_adim int, p_metin text default null, p_cizim text default null, p_ek text default null) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); o oyun.po_oda; y oyun.po_uye; i int[]; m text; c text; e text;
begin
  select * into o from oyun.po_oda where id = p_oda for update; select * into y from oyun.po_uye where oda_id = p_oda and user_id = p.id and acik;
  if y.oda_id is null or o.durum <> 'oyunda' then raise exception 'Bu oyunda koltuğun yok.'; end if;
  i := oyun.po_isi(o, y.koltuk);
  if i is null or i[1] is distinct from p_tur or i[2] is distinct from p_adim or o.asama = 'oyla' then return oyun.po_json(o, p.id); end if;   -- süre dolmuş, oyun ilerlemiş
  if o.asama = 'adim' and p_adim % 2 = 1 then
    c := coalesce(p_cizim, ''); if char_length(c) > 16000 or c !~ '^([0-9a-f][0-3]([0-9a-z]{4})+;)*$' then raise exception 'Çizim gönderilemedi, biraz sadeleştir.'; end if;
    if c = '' then raise exception 'Önce bir şey çiz.'; end if;
  else
    m := oyun.po_yazi(regexp_replace(coalesce(p_metin, ''), '\s+', ' ', 'g'), case o.asama when 'adim' then 70 when 'lider' then 80 else 110 end, o.oyun = 'manset');
    if o.asama = 'lider' then e := case when p_ek in ('Gururlu','Öfkeli','Ağlamaklı','Neşeli') then p_ek else 'Gururlu' end; end if;
  end if;
  insert into oyun.po_is(oda_id, tur, adim, koltuk, user_id, metin, cizim, ek) values (o.id, i[1], i[2], y.koltuk, p.id, m, c, e) on conflict do nothing;
  update oyun.po_uye set ih = 0, uyur = false, son = clock_timestamp() where oda_id = o.id and koltuk = y.koltuk;
  o := oyun.po_yokla(o); return oyun.po_json(o, p.id);
end $f$;
-- Çeviri oyu: oyuncu ve seyirci. Süre bitene kadar değiştirilebilir (oyuncular tamamlanınca tur geçer).
create or replace function public.po_oyla(p_oda bigint, p_tur int, p_i int) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); o oyun.po_oda; y oyun.po_uye; h int;
begin
  select * into o from oyun.po_oda where id = p_oda for update; if o.id is null or o.oyun <> 'tercuman' then raise exception 'Oda bulunamadı.'; end if;
  if o.durum <> 'oyunda' or o.asama <> 'oyla' or o.tur is distinct from p_tur then return oyun.po_json(o, p.id); end if;
  select koltuk into h from oyun.po_ceviriler(o.id, o.tur) where i = p_i; if h is null then raise exception 'Çeviri bulunamadı.'; end if;
  select * into y from oyun.po_uye where oda_id = o.id and user_id = p.id; if h = y.koltuk then raise exception 'Kendi çevirine oy veremezsin.'; end if;
  if y.acik then
    insert into oyun.po_is(oda_id, tur, adim, koltuk, user_id, hedef) values (o.id, o.tur, 2, y.koltuk, p.id, h) on conflict (oda_id, tur, adim, koltuk) do update set hedef = excluded.hedef;
    update oyun.po_uye set ih = 0, uyur = false, son = clock_timestamp() where oda_id = o.id and koltuk = y.koltuk; o := oyun.po_yokla(o);
  else
    if not oyun.po_bakar(o, p.id) then raise exception 'Bu oda izleyiciye kapalı.'; end if;
    insert into oyun.po_oy(oda_id, tur, adim, user_id, hedef) values (o.id, o.tur, 2, p.id, h) on conflict (oda_id, tur, adim, user_id) do update set hedef = excluded.hedef;
  end if;
  return oyun.po_json(o, p.id);
end $f$;
create or replace function public.po_begen(p_oda bigint, p_z int, p_adim int) returns boolean language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); o oyun.po_oda;
begin
  select * into o from oyun.po_oda where id = p_oda and oyun = 'manset'; if o.id is null or not oyun.po_bakar(o, p.id) or not (o.durum = 'bitti' or (o.asama = 'goster' and p_z <= o.tur)) then raise exception 'Bu sayfa şu an beğenilemez.'; end if;
  if exists (select 1 from oyun.po_is where oda_id = p_oda and tur = p_z and adim = p_adim and user_id = p.id) then raise exception 'Kendi sayfanı beğenemezsin.'; end if;
  if not exists (select 1 from oyun.po_is where oda_id = p_oda and tur = p_z and adim = p_adim) then raise exception 'Sayfa bulunamadı.'; end if;
  delete from oyun.po_oy where oda_id = p_oda and tur = p_z and adim = p_adim and user_id = p.id; if found then perform oyun.po_sinyal(o.id, false); return false; end if;
  insert into oyun.po_oy(oda_id, tur, adim, user_id) values (p_oda, p_z, p_adim, p.id) on conflict do nothing; perform oyun.po_sinyal(o.id, false); return true;
end $f$;
create or replace function public.po_davet_et(p_oda bigint, p_kad text) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); h oyun.profiller; o oyun.po_oda; t timestamptz := oyun.simdi();
begin
  select * into o from oyun.po_oda where id = p_oda; if o.id is null or o.durum <> 'bekliyor' or not exists (select 1 from oyun.po_uye where oda_id = o.id and user_id = p.id) then raise exception 'Bu oda kapandı.'; end if;
  h := oyun.profil_bul(p_kad); if h.id = p.id then raise exception 'Kendini davet edemezsin.'; end if;
  if coalesce(h.yasakli, false) then raise exception 'Oyuncu bulunamadı.'; end if; if not oyun.kht_gorur(h.id) then raise exception 'Oyun Salonu bu oyuncuya henüz açık değil.'; end if;
  if not o.oyun = any(oyun.salon_oyunlar(h.id)) then raise exception 'Bu oyuncunun oyunu henüz yenilenmemiş. Oyunu kapatıp açınca davet edebilirsin.'; end if;
  if oyun.engelli(h.id, p.id) or oyun.engelli(p.id, h.id) then raise exception 'Bu oyuncuyla aranızda engelleme var.'; end if;
  if exists (select 1 from oyun.kht_tercih where user_id = h.id and davet_yok > t) then raise exception 'Bu oyuncu bugün davet almıyor.'; end if;
  if oyun.salon_mesgul(h.id) then raise exception 'Bu oyuncu şu an başka bir masada oynuyor.'; end if;
  if exists (select 1 from oyun.po_davet where oda_id = o.id and user_id = h.id) or exists (select 1 from oyun.po_uye where oda_id = o.id and user_id = h.id) then raise exception 'Bu oyuncuyu bu odaya zaten davet ettin.'; end if;
  if (select count(*) from oyun.po_davet where davet_eden = p.id and zaman > t - interval '24 hours') >= 40 then raise exception 'Bugünlük davet hakkın doldu.'; end if;
  if (select count(*) from oyun.po_davet where davet_eden = p.id and user_id = h.id and zaman > t - interval '1 hour') >= 2 then raise exception 'Bu oyuncuyu son bir saatte iki kez davet ettin. Biraz bekle.'; end if;
  insert into oyun.po_davet(oda_id, user_id, davet_eden, zaman) values (o.id, h.id, p.id, t);
  perform oyun.bildir(h.id, format('%s seni %s oyununa çağırıyor. Sohbet › Oyun Salonu''ndan odaya oturabilirsin.', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad), case o.oyun when 'manset' then 'Kulaktan Kulağa Manşet' else 'Tercüman' end));
  perform oyun.canli_sinyal('kutu:' || h.id); perform oyun.po_sinyal(o.id, false);
end $f$;
create or replace function public.po_davet_red(p_oda bigint) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); begin update oyun.po_davet set red = true where oda_id = p_oda and user_id = p.id and not red; if found then perform oyun.po_sinyal(p_oda, false); end if; end $f$;
create or replace function public.po_tepki(p_oda bigint, p_kod int) returns int[] language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); o oyun.po_oda; v int[]; t timestamptz := clock_timestamp();
begin
  if p_kod is null or p_kod not between 0 and 3 then raise exception 'Tepki bulunamadı.'; end if;
  select * into o from oyun.po_oda where id = p_oda; if o.id is null or o.durum <> 'oyunda' then raise exception 'Bu oyun bitti.'; end if; if not oyun.po_bakar(o, p.id) then raise exception 'Bu oda izleyiciye kapalı.'; end if;
  insert into oyun.po_izle as z (oda_id, user_id, son, tepki) values (o.id, p.id, case when exists (select 1 from oyun.po_uye where oda_id = o.id and user_id = p.id) then t - interval '1 day' else t end, t) on conflict (oda_id, user_id) do update set tepki = t where z.tepki is null or z.tepki < t - interval '2 seconds';
  if not found then return o.tepki; end if;
  update oyun.po_oda set tepki[p_kod + 1] = tepki[p_kod + 1] + 1 where id = o.id returning tepki into v; perform oyun.po_sinyal(o.id, false); return v;
end $f$;
create or replace function public.po_seyirci_yaz(p_oda bigint, p_metin text) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); o oyun.po_oda; t timestamptz := clock_timestamp();
begin
  if not (select seyirci from oyun.kht_ayar where id) then raise exception 'Seyirci sohbeti şu an kapalı.'; end if;
  select * into o from oyun.po_oda where id = p_oda; if o.id is null or o.durum <> 'oyunda' then raise exception 'Bu oyun bitti.'; end if;
  if exists (select 1 from oyun.po_uye where oda_id = o.id and user_id = p.id and acik) then raise exception 'Oynarken seyirci sohbetine yazamazsın.'; end if; if not oyun.po_bakar(o, p.id) then raise exception 'Bu oda izleyiciye kapalı.'; end if;
  if oyun.mod_kisit_aktif(p.id, 'sustur') then raise exception 'Şu an mesaj gönderemezsin.'; end if; perform oyun.yazabilir_mi(p, oyun.simdi());
  perform pg_advisory_xact_lock(hashtextextended('khts:' || p.id, 0));
  if exists (select 1 from oyun.po_seyirci where user_id = p.id and zaman > t - interval '3 seconds') or (select count(*) from oyun.po_seyirci where user_id = p.id and zaman > t - interval '1 minute') >= 10 then raise exception 'Çok hızlı yazıyorsun, birkaç saniye bekle.'; end if;
  insert into oyun.po_seyirci(oda_id, user_id, metin, zaman) values (o.id, p.id, oyun.po_yazi(regexp_replace(coalesce(p_metin, ''), '\s+', ' ', 'g'), 140, false), t); perform oyun.po_sinyal(o.id, false);
end $f$;
-- Görevli: şikâyet edilen sayfayı gizler
create or replace function public.po_gizle(p_oda bigint, p_tur int, p_adim int, p_koltuk int) returns void language plpgsql volatile security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.kht_oyuncu(); r oyun.po_is;
begin
  if not oyun.dvr_gorevli(p) then raise exception 'Bu işlem için yetkin yok.'; end if;
  update oyun.po_is set gizli = true, cizim = case when cizim is not null then '' end where oda_id = p_oda and tur = p_tur and adim = p_adim and (p_koltuk is null or koltuk = p_koltuk) returning * into r; if r.oda_id is null then raise exception 'Sayfa bulunamadı.'; end if;
  perform oyun.mod_log(p, 'parti_oyun_gizle', (select kad from oyun.profiller where id = r.user_id), 'oda ' || p_oda || ', ' || p_tur || '/' || p_adim || ': ' || coalesce(r.metin, 'çizim')); perform oyun.po_sinyal(p_oda, false);
end $f$;

-- ---------------------------------------------------------------- DÜZENLİ İŞ (dakikada bir)
create or replace function oyun.po_tick() returns void language plpgsql volatile set search_path = '' as $f$
declare r record; t timestamptz := clock_timestamp();
begin
  for r in select id from oyun.po_oda where durum = 'oyunda' and son_at < t - interval '4 seconds' order by son_at limit 200 loop
    begin perform oyun.po_sure(r.id); exception when others then raise warning 'po_sure %: %', r.id, sqlerrm; end;
  end loop;
  -- bekleme odasında 2 dakikadır görünmeyen kalkar; odada kimse kalmazsa kapanır
  for r in select y.oda_id, y.user_id from oyun.po_uye y join oyun.po_oda o on o.id = y.oda_id and o.durum = 'bekliyor' where y.user_id is not null and y.son < t - interval '2 minutes' limit 200 loop
    begin perform oyun.po_ayril(r.oda_id, r.user_id); exception when others then raise warning 'po_ayril %: %', r.oda_id, sqlerrm; end;
  end loop;
  if extract(minute from t)::int = 11 then
    delete from oyun.po_izle where son < t - interval '1 hour' and coalesce(tepki, son) < t - interval '1 hour';
    delete from public.canli_sinyal s where s.anahtar ~ '^yayin:po:[0-9]+$' and s.zaman < t - interval '1 day';
    delete from oyun.po_oda where id in (select id from oyun.po_oda where durum in ('bitti','iptal') and bitis < t - interval '14 days' limit 500);
  end if;
end $f$;
do $z$ begin
  if to_regclass('oyun.zamanlayici_adim') is not null then insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif) values ('parti_oyunlari', 'select oyun.po_tick()', 1, 0, 147, true) on conflict (adim) do nothing; end if;
end $z$;
do $yetki$ declare r regprocedure; begin
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname like 'po\_%' loop
    execute format('revoke all on function %s from public, anon', r); execute format('grant execute on function %s to authenticated, service_role', r);
  end loop;
  for r in select p.oid::regprocedure from pg_proc p where p.pronamespace = 'oyun'::regnamespace and (p.proname like 'po\_%' or p.proname like 'salon\_%') loop execute format('revoke all on function %s from public, anon, authenticated', r); end loop;
end $yetki$;
