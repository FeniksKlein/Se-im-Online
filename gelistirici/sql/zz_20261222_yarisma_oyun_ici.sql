-- 22.12.2026 · SİYASET YARIŞMASI: OYUN İÇİ SORULAR (Ercan: "25. soruyu çıkart, diğerlerini harmanla, yarışmalara en az 2 tane çıkacak şekilde ekle")
-- Cevap internette yok: soru ve şıklar yarışmadan 10 dk önce CANLI OYUN VERİSİNDEN üretilir (sy_hazirla). Bakan değişirse cevap da değişir.
--  • oyun.sy_kalip: 27 kalıp ailesi (onaylanan 32 örnek; bakan soruları tek aile). aktif=false ile kapatılır; son_kullanim en eski olan öne geçer.
--  • oyun.sy_ayar.oyun_ici_en_az / _en_cok (2 / 4): her yarışmada bu aralıkta rastgele sayı; biri mutlaka zor bölümde, bölüm başına en çok 2.
--  • Üretilemeyen kalıp (makam boş, eşitlik var…) atlanır. Hiç üretilemezse yarışma genel sorularla yapılır, ertelenmez.
--  • Soru metni tarih taşır (sy_soru.soru benzersiz). Üretilen soru genel havuza asla dönmez (tetikleyici).
--  • Uydurma parti adları DEPOYA YAZILMAZ (cevabı ele verir): yalnız canlı oyun.sy_uydurma_parti tablosunda.
alter table oyun.sy_soru add column if not exists kalip text;
alter table oyun.sy_ayar add column if not exists oyun_ici_en_az int not null default 2, add column if not exists oyun_ici_en_cok int not null default 4;

create table if not exists oyun.sy_kalip (
  kod text primary key, zorluk smallint not null check (zorluk between 1 and 3), aktif boolean not null default true, son_kullanim timestamptz);
create table if not exists oyun.sy_uydurma_parti (ad text primary key);
alter table oyun.sy_kalip enable row level security;
alter table oyun.sy_uydurma_parti enable row level security;
revoke all on oyun.sy_kalip, oyun.sy_uydurma_parti from public, anon, authenticated;

-- Sabit cevaplı kalıpların şıkları yalnız canlı tabloda (veri: {dogru, yanlis[]}); depoya yazılmaz.
alter table oyun.sy_kalip add column if not exists veri jsonb;
insert into oyun.sy_kalip (kod, zorluk) values
  ('uydurma_parti',1), ('parti_gb',1), ('parti_kisaltma',1), ('parti_uye',1), ('parti_slogan',1),
  ('bakan',2), ('tbmm_baskani',2), ('ym_baskani',2), ('bel_baskani',2), ('son_parti',2), ('gb_partisi',2), ('meclis_birinci',2), ('kurucu_degil',2), ('ilk_cb',2), ('dernek_uye',2),
  ('cb_yardimcisi',3), ('baro_baskani',3), ('buyukelci',3), ('kisi_bakanlik',3), ('kapanan_parti',3), ('ilk_tbmm',3), ('ilk_parti',3), ('ilk_gazete',3), ('ilk_kanun',3), ('tv_sahibi',3), ('gazete_sahibi',3), ('kitap_satis',3)
on conflict (kod) do nothing;

create or replace function oyun.sy_kalip_koru() returns trigger language plpgsql set search_path = '' as $f$
begin
  if new.kalip is not null and new.kullanildi is null then new.aktif := false; end if;
  return new;
end $f$;
drop trigger if exists sy_kalip_koru on oyun.sy_soru;
create trigger sy_kalip_koru before insert or update on oyun.sy_soru for each row execute function oyun.sy_kalip_koru();

-- Doğru cevap + 3 farklı yanlış şık. Yetmezse null.
create or replace function oyun.sy_siklar(p_dogru text, p_aday text[]) returns jsonb language sql volatile set search_path = '' as $f$
  with d as (select btrim(p_dogru) x),
       a as (select distinct on (oyun.arama_katla(btrim(u))) btrim(u) x from unnest(p_aday) u, d
              where nullif(btrim(u), '') is not null and char_length(btrim(u)) <= 80 and oyun.arama_katla(btrim(u)) <> oyun.arama_katla(d.x)
              order by oyun.arama_katla(btrim(u))),
       s as (select x from a order by random() limit 3)
  select case when nullif(d.x, '') is not null and char_length(d.x) <= 80 and (select count(*) from s) = 3
              then jsonb_build_array(d.x) || (select jsonb_agg(s.x) from s) end from d
$f$;

create or replace function oyun.sy_oyun_soru(p_kalip text) returns jsonb language plpgsql volatile security definer set search_path = '' as $f$
declare s text; d text; y text[]; o jsonb; a text; r record; n numeric; m numeric; tarihli boolean := true; gun text := to_char(oyun.simdi() at time zone 'Europe/Istanbul', 'DD.MM.YYYY');
  makam text[];
begin
  -- Yanlış şıklar için bugün makamı olan oyuncular
  select array_agg(distinct oyun.gorunen_ad(k.user_id)) into makam from oyun.makamlar k
   where k.bit is null and k.tur in ('bakan','cb_yardimcisi','tbmm','bskv','grup_bskv','elci');
  case p_kalip
  when 'uydurma_parti' then
    select u.ad into d from oyun.sy_uydurma_parti u where not exists (select 1 from oyun.partiler p where oyun.arama_katla(p.ad) = oyun.arama_katla(u.ad))
       and not exists (select 1 from oyun.sy_soru q where q.kalip = p_kalip and q.secenekler ->> 0 = u.ad) order by random() limit 1;
    select array_agg(p.ad) into y from oyun.partiler p where not coalesce(p.kapali, false);
    s := 'Hangi parti oyunda YOKTUR?'; a := d || ' uydurma bir isim.';
  when 'parti_gb' then
    select p.ad, oyun.gorunen_ad(p.gb) gb into r from oyun.partiler p where not coalesce(p.kapali, false) and p.gb is not null order by random() * greatest(1, (select count(*) from oyun.profiller x where x.parti_id = p.id)) desc limit 1;
    d := r.gb; s := format('%s genel başkanı kimdir?', r.ad);
    select array_agg(oyun.gorunen_ad(p.gb)) into y from oyun.partiler p where not coalesce(p.kapali, false) and p.gb is not null;
  when 'gb_partisi' then
    select p.ad, oyun.gorunen_ad(p.gb) gb into r from oyun.partiler p where not coalesce(p.kapali, false) and p.gb is not null order by random() limit 1;
    d := r.ad; s := format('%s hangi partinin genel başkanıdır?', r.gb);
    select array_agg(p.ad) into y from oyun.partiler p where not coalesce(p.kapali, false);
  when 'parti_kisaltma' then
    select p.ad, p.kisa into r from oyun.partiler p where not coalesce(p.kapali, false) order by random() limit 1;
    d := r.ad; s := format('Oyunda "%s" hangi partinin kısaltmasıdır?', r.kisa);
    select array_agg(p.ad) into y from oyun.partiler p where not coalesce(p.kapali, false);
  when 'parti_slogan' then
    select p.ad, btrim(k.slogan) slogan into r from oyun.partiler p join oyun.parti_kimlik k on k.parti_id = p.id
     where not coalesce(p.kapali, false) and char_length(btrim(k.slogan)) between 8 and 110
       and position(oyun.arama_katla(split_part(p.ad, ' ', 1) || ' ' || split_part(p.ad, ' ', 2)) in oyun.arama_katla(k.slogan)) = 0
       and not (oyun.arama_katla(p.kisa) = any (regexp_split_to_array(oyun.arama_katla(k.slogan), '[^a-z0-9]+')))
     order by random() limit 1;
    d := r.ad; s := format('"%s" hangi partinin sloganıdır?', r.slogan);
    select array_agg(p.ad) into y from oyun.partiler p where not coalesce(p.kapali, false);
  when 'parti_uye' then
    select x.ad, x.n, lead(x.n) over (order by x.n desc) m into r from (select p.ad, count(*) n from oyun.partiler p join oyun.profiller pr on pr.parti_id = p.id and not pr.yasakli where not coalesce(p.kapali, false) group by p.id, p.ad) x order by x.n desc limit 1;
    if r.n < coalesce(r.m, 0) * 1.05 then return null; end if;
    d := r.ad; s := 'Oyunda üyesi en çok olan parti hangisidir?';
    select array_agg(p.ad) into y from oyun.partiler p where not coalesce(p.kapali, false);
  when 'meclis_birinci' then
    select x.ad, x.n, lead(x.n) over (order by x.n desc) m into r from (select p.ad, count(*) n from oyun.makamlar k join oyun.profiller pr on pr.id = k.user_id join oyun.partiler p on p.id = pr.parti_id
       where k.tur = 'mv' and k.bit is null group by p.id, p.ad) x order by x.n desc limit 1;
    if r.n < coalesce(r.m, 0) * 1.05 then return null; end if;
    d := r.ad; s := 'TBMM''de en çok milletvekili olan parti hangisidir?';
    select array_agg(p.ad) into y from oyun.partiler p where not coalesce(p.kapali, false);
  when 'son_parti' then
    select p.ad, p.kurulus into r from oyun.partiler p where not coalesce(p.kapali, false) order by p.kurulus desc limit 1;
    d := r.ad; s := 'Oyunda en son kurulan parti hangisidir?'; a := to_char(r.kurulus at time zone 'Europe/Istanbul', 'DD.MM.YYYY') || ' tarihinde kuruldu.';
    select array_agg(p.ad) into y from oyun.partiler p where not coalesce(p.kapali, false);
  when 'kurucu_degil' then
    select p.ad into d from oyun.partiler p where not coalesce(p.kapali, false) and not coalesce(p.sistem, false) order by random() limit 1;
    s := 'Hangisi oyunun açılışındaki kurucu partilerden biri DEĞİLDİR?'; a := d || ' oyun açıldıktan sonra kuruldu.';
    select array_agg(p.ad) into y from oyun.partiler p where p.sistem;
  when 'kapanan_parti' then
    select upper(translate(p.ad, 'iı', 'İI')) into d from oyun.partiler p where p.kapali order by random() limit 1;
    s := 'Hangi parti artık kapanmıştır?';
    select array_agg(upper(translate(p.ad, 'iı', 'İI'))) into y from oyun.partiler p where not coalesce(p.kapali, false);
  when 'bakan' then
    select replace(b.ad, 'Bakanlığı', 'Bakanı') ad, oyun.gorunen_ad(k.user_id) kisi into r from oyun.makamlar k join oyun.bakanliklar b on b.kod = k.bakanlik where k.tur = 'bakan' and k.bit is null order by random() limit 1;
    d := r.kisi; s := format('Oyunda %s kimdir?', r.ad);
    select array_agg(oyun.gorunen_ad(k.user_id)) into y from oyun.makamlar k where k.tur = 'bakan' and k.bit is null;
  when 'kisi_bakanlik' then
    select b.ad, oyun.gorunen_ad(k.user_id) kisi into r from oyun.makamlar k join oyun.bakanliklar b on b.kod = k.bakanlik where k.tur = 'bakan' and k.bit is null order by random() limit 1;
    d := r.ad; s := format('%s hangi bakanlığın başındadır?', r.kisi);
    select array_agg(b.ad) into y from oyun.makamlar k join oyun.bakanliklar b on b.kod = k.bakanlik where k.tur = 'bakan' and k.bit is null;
  when 'cb_yardimcisi' then
    select k.bakanlik no, oyun.gorunen_ad(k.user_id) kisi into r from oyun.makamlar k where k.tur = 'cb_yardimcisi' and k.bit is null and k.bakanlik ~ '^[0-9]$' order by random() limit 1;
    d := r.kisi; s := format('Oyunda %s. Cumhurbaşkanı Yardımcısı kimdir?', r.no); y := makam;
  when 'tbmm_baskani' then
    select oyun.gorunen_ad(k.user_id) into d from oyun.makamlar k where k.tur = 'tbmm' and k.bit is null limit 1;
    s := 'Oyunda TBMM Başkanı kimdir?';
    select array_agg(oyun.gorunen_ad(k.user_id)) into y from oyun.makamlar k where k.tur in ('bskv','grup_bskv') and k.bit is null;
  when 'ym_baskani' then
    select oyun.gorunen_ad(u.user_id) into d from oyun.mahkeme_uye u where u.sira = 1 and u.user_id is not null limit 1;
    s := 'Oyunda Yüksek Mahkeme Başkanı kimdir?'; y := makam;
  when 'baro_baskani' then
    select oyun.gorunen_ad(b.baskan) into d from oyun.baro b where b.baskan is not null limit 1;
    s := 'Oyunda Baro Başkanı kimdir?'; y := makam;
  when 'buyukelci' then
    select u.ad, oyun.gorunen_ad(k.user_id) kisi into r from oyun.makamlar k join oyun.dunya_ulke u on u.kod = k.bakanlik where k.tur = 'elci' and k.bit is null order by random() limit 1;
    d := r.kisi; s := format('Oyunda Türkiye''nin %s Büyükelçisi kimdir?', r.ad);
    select array_agg(oyun.gorunen_ad(k.user_id)) into y from oyun.makamlar k where k.tur = 'elci' and k.bit is null;
  when 'bel_baskani' then
    select i.ad, oyun.gorunen_ad(k.user_id) kisi into r from oyun.makamlar k join oyun.iller i on i.id = k.il_id where k.tur = 'bel' and k.bit is null order by i.mv * random() desc limit 1;
    d := r.kisi; s := format('Oyunda %s Belediye Başkanı kimdir?', r.ad);
    select array_agg(oyun.gorunen_ad(k.user_id)) into y from oyun.makamlar k where k.tur = 'bel' and k.bit is null;
  when 'ilk_cb' then
    tarihli := false; select oyun.gorunen_ad(k.user_id) into d from oyun.makamlar k where k.tur = 'cb' order by k.bas limit 1;
    s := 'Oyunun ilk Cumhurbaşkanı kimdir?';
    select array_agg(distinct oyun.gorunen_ad(k.user_id)) into y from oyun.makamlar k where k.tur in ('cb','tbmm','cb_yardimcisi');
  when 'ilk_tbmm' then
    tarihli := false; select oyun.gorunen_ad(k.user_id) into d from oyun.makamlar k where k.tur = 'tbmm' order by k.bas limit 1;
    s := 'Oyunun ilk TBMM Başkanı kimdir?';
    select array_agg(distinct oyun.gorunen_ad(k.user_id)) into y from oyun.makamlar k where k.tur in ('cb','tbmm','bskv');
  when 'ilk_parti' then
    tarihli := false; select p.ad into d from oyun.partiler p where p.kurucu is not null order by p.kurulus limit 1;
    s := 'Oyuncuların oyunda kurduğu ilk parti hangisidir?';
    select array_agg(p.ad) into y from oyun.partiler p where p.kurucu is not null and not coalesce(p.kapali, false);
  when 'ilk_gazete' then
    tarihli := false; select g.ad into d from oyun.oyuncu_gazeteleri g order by g.kurulus limit 1;
    s := 'Oyunda kurulan ilk gazete hangisidir?';
    select array_agg(g.ad) into y from oyun.oyuncu_gazeteleri g where g.aktif and g.ad !~* '\mamk\M';
  when 'ilk_kanun' then
    tarihli := false; s := 'Oyunda yürürlüğe giren ilk kanun ne hakkındaydı?';
    select k.veri ->> 'dogru', array(select jsonb_array_elements_text(k.veri -> 'yanlis')) into d, y from oyun.sy_kalip k where k.kod = p_kalip;
  when 'tv_sahibi' then
    select k.ad, oyun.gorunen_ad(k.sahip) kisi into r from oyun.tv_kanal k where k.aktif and k.ad !~* '\mamk\M' and (select count(*) from oyun.tv_kanal z where z.aktif and oyun.arama_katla(z.ad) = oyun.arama_katla(k.ad)) = 1 order by random() limit 1;
    d := r.kisi; s := format('Oyunda "%s" adlı TV kanalının sahibi kimdir?', btrim(r.ad));
    select array_agg(oyun.gorunen_ad(k.sahip)) into y from oyun.tv_kanal k where k.aktif;
  when 'gazete_sahibi' then
    select g.ad, oyun.gorunen_ad(g.sahip) kisi into r from oyun.oyuncu_gazeteleri g where g.aktif and g.ad !~* '\mamk\M' and (select count(*) from oyun.oyuncu_gazeteleri z where z.aktif and oyun.arama_katla(z.ad) = oyun.arama_katla(g.ad)) = 1 order by random() limit 1;
    d := r.kisi; s := format('Oyunda "%s" adlı gazetenin sahibi kimdir?', btrim(r.ad));
    select array_agg(oyun.gorunen_ad(g.sahip)) into y from oyun.oyuncu_gazeteleri g where g.aktif;
  when 'kitap_satis' then
    select max(x.satilan) filter (where x.rn = 1), max(x.satilan) filter (where x.rn = 2), max(x.baslik) filter (where x.rn = 1), array_agg(x.baslik) into n, m, d, y
      from (select b.baslik, b.satilan, row_number() over (order by b.satilan desc) rn from oyun.uc_kitap b where b.durum = 'yayinda' order by b.satilan desc limit 8) x;
    if n < coalesce(m, 0) * 1.05 then return null; end if;
    s := 'Oyunda bugüne kadar en çok satan kitap hangisidir?';
  when 'dernek_uye' then
    select max(x.n) filter (where x.rn = 1), max(x.n) filter (where x.rn = 2), max(x.ad) filter (where x.rn = 1), array_agg(x.ad) into n, m, d, y
      from (select k.ad, count(*) n, row_number() over (order by count(*) desc) rn from oyun.dernekler k join oyun.dernek_uyeler u on u.dernek_id = k.id where not coalesce(k.kapali, false) group by k.id, k.ad order by count(*) desc limit 8) x;
    if n < coalesce(m, 0) * 1.05 then return null; end if;
    s := 'Oyunda üyesi en çok olan dernek hangisidir?';
  else return null;
  end case;
  o := oyun.sy_siklar(d, y);
  if s is null or o is null then return null; end if;
  if tarihli then s := s || ' (' || gun || ')'; end if;
  if char_length(s) > 220 then return null; end if;
  return jsonb_build_object('soru', s, 'secenekler', o, 'aciklama', coalesce(a, 'Doğru cevap: ' || btrim(d) || '.'));
end $f$;

-- Yarışmaya p_adet oyun içi soru üretir; üretilen sayıyı döndürür.
create or replace function oyun.sy_oyun_ici_ekle(p_yarisma bigint, p_adet int) returns int language plpgsql volatile security definer set search_path = '' as $f$
declare k record; q jsonb; n int := 0; bolum int[] := array[0,0,0]; i int;
begin
  for k in select x.kod, x.zorluk, x.son_kullanim from (select s.*, row_number() over (partition by s.zorluk = 3 order by s.son_kullanim nulls first, random()) rn from oyun.sy_kalip s where s.aktif) x
            order by (x.zorluk = 3 and x.rn = 1) desc, x.son_kullanim nulls first, random() loop
    exit when n >= p_adet;
    continue when bolum[k.zorluk] >= 2;
    begin
      q := oyun.sy_oyun_soru(k.kod);
      if q is not null then
        insert into oyun.sy_soru (zorluk, kategori, soru, secenekler, dogru, aciklama, kaynak, kullanildi, kalip)
        values (k.zorluk, 'Oyun içi', q ->> 'soru', q -> 'secenekler', 0, left(q ->> 'aciklama', 300), 'oyun', p_yarisma, k.kod) on conflict (soru) do nothing;
        get diagnostics i = row_count;
        if i > 0 then
          update oyun.sy_kalip set son_kullanim = oyun.simdi() where kod = k.kod;
          n := n + 1; bolum[k.zorluk] := bolum[k.zorluk] + 1;
        end if;
      end if;
    exception when others then raise warning 'oyun içi soru üretilemedi (%): %', k.kod, sqlerrm;
    end;
  end loop;
  return n;
end $f$;

create or replace function oyun.sy_hazirla(p_yarisma bigint) returns boolean language plpgsql set search_path = '' as $f$
declare a oyun.sy_ayar; y oyun.sy_yarisma; r record; z timestamptz; k timestamptz; n int := 0;
begin
  select * into a from oyun.sy_ayar;
  select * into y from oyun.sy_yarisma where id = p_yarisma for update;
  if exists (select 1 from oyun.sy_yarisma_soru where yarisma_id = y.id) then return true; end if;
  begin
    perform oyun.sy_oyun_ici_ekle(y.id, a.oyun_ici_en_az + floor(random() * (greatest(a.oyun_ici_en_cok, a.oyun_ici_en_az) - a.oyun_ici_en_az + 1))::int);
  exception when others then raise warning 'oyun içi sorular eklenemedi: %', sqlerrm;
  end;
  -- Bölüm başına 5 soru: önce bu yarışma için üretilen oyun içi sorular, kalanı genel havuzdan.
  if exists (select 1 from generate_series(1,3) g where (select count(*) from oyun.sy_soru s where s.zorluk = g and s.aktif
       and ((s.kalip is null and s.kullanildi is null) or (s.kalip is not null and s.kullanildi = y.id))) < 5) then
    update oyun.sy_soru set kullanildi = null where kalip is not null and kullanildi = y.id;   -- tetikleyici kapatır, havuza dönmez
    return false;
  end if;
  z := y.bas;
  for r in select * from (
             select b.id, b.zorluk, row_number() over (partition by b.zorluk order by random()) sira from (
               select s.id, s.zorluk, row_number() over (partition by s.zorluk order by (s.kalip is not null) desc, random()) rn from oyun.sy_soru s
                where s.aktif and ((s.kalip is null and s.kullanildi is null) or (s.kalip is not null and s.kullanildi = y.id))) b
              where b.rn <= 5) x order by x.zorluk, x.sira loop
    n := n + 1;
    k := z + make_interval(secs => (a.hazir_ms / 1000.0) + a.sure[r.zorluk]);
    insert into oyun.sy_yarisma_soru(yarisma_id, no, soru_id, acilis, kapanis, son) values (y.id, n, r.id, z, k, k + make_interval(secs => a.pay_ms / 1000.0));
    z := k + make_interval(secs => (a.pay_ms + a.ara_ms) / 1000.0);
  end loop;
  update oyun.sy_soru s set kullanildi = y.id from oyun.sy_yarisma_soru q where q.yarisma_id = y.id and q.soru_id = s.id;
  return true;
end $f$;

revoke all on function oyun.sy_kalip_koru(), oyun.sy_siklar(text, text[]), oyun.sy_oyun_soru(text), oyun.sy_oyun_ici_ekle(bigint, int), oyun.sy_hazirla(bigint) from public, anon, authenticated;
