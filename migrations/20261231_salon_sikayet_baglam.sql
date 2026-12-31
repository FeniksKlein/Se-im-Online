-- 31.12.2026: Oyun Salonu şikâyetlerinde önü arkası (Ercan: "Önü arkası ne mesajın sorunun falan oyunlarda anlaşılmıyor").
-- alti_oyun, okey ve masa_yazisma'dan SONRA çalışır: yo_gonder'i yerinde yamalar; mod_salon_liste'nin SON hâli buradadır.
--  1) Süzgecin durdurduğu yazı artık hangi tur ve hangi hanede yazıldığını saklar (yo_suzgec.tur_no, hane).
--  2) oyun.osk_an(şikâyet): o anki soru + oyuncunun o turda yazdıkları + ötekilerin yazdıkları. Oda durdukça canlı okunur,
--     şikâyet açılınca ve karar verilince osk.an'a da yazılır (odalar 14 günde silinir, kararlar 120 gün durur).
alter table oyun.yo_suzgec add column if not exists tur_no int;
alter table oyun.yo_suzgec add column if not exists hane int;
alter table oyun.osk add column if not exists an jsonb;

-- "harf F, hayvan" · "3. madde" · "2. ipucu turu"
create or replace function oyun.osk_yer(o oyun.po_oda, p_tur int, p_hane int) returns text language sql stable set search_path = '' as $f$
  select case when p_tur is null then null
    when o.oyun = 'isim' then 'harf ' || coalesce(o.veri -> 'harf' ->> p_tur, '?') || coalesce(', ' || (array['isim','şehir','hayvan','bitki','eşya','meslek'])[p_hane + 1], '')
    when o.oyun = 'ansik' then (p_tur + 1) || '. madde' when o.oyun = 'kostebek' then case when p_tur = 9 then 'son tahmin' else (p_tur + 1) || '. ipucu turu' end
    when o.oyun = 'manset' then (p_tur + 1) || '. gazete' || coalesce(', ' || (p_hane + 1) || '. sayfa', '') else (p_tur + 1) || '. tur' end $f$;

create or replace function oyun.osk_koltuk_ad(p_oda bigint, p_koltuk int) returns text language sql stable set search_path = '' as $f$
  select coalesce(u.bot, nullif(btrim(q.ad_soyad), ''), q.kad, 'Oyuncu') from oyun.po_uye u left join oyun.profiller q on q.id = u.user_id where u.oda_id = p_oda and u.koltuk = p_koltuk $f$;

-- Moderatörün gördüğü "önü arkası". soru: oyuncudan istenen · suz: süzgecin nedenleri · g: başlıklı satır kümeleri (ad, m, v: şikâyet edilen, c: çizim, n: kaç kez)
create or replace function oyun.osk_an(q oyun.osk) returns jsonb language plpgsql stable set search_path = '' as $f$
declare o oyun.po_oda; z oyun.po_seyirci; tn int := q.tur; hn int := q.adim; k int := q.koltuk; s text; g jsonb := '[]'; l jsonb; sz text[]; a text; b text; v_hane text[] := array['İsim','Şehir','Hayvan','Bitki','Eşya','Meslek'];
begin
  select * into o from oyun.po_oda where id = q.oda_id; if o.id is null then return null; end if;
  if q.seyirci_id is not null then
    select * into z from oyun.po_seyirci where id = q.seyirci_id; if z.id is null then return null; end if;
    select jsonb_agg(jsonb_build_object('ad', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad), 'm', x.metin, 'v', x.id = z.id, 's', to_char(x.zaman at time zone 'Europe/Istanbul', 'HH24:MI:SS')) order by x.id) into l
      from ((select * from oyun.po_seyirci where oda_id = o.id and oyuncu = z.oyuncu and id <= z.id order by id desc limit 9) union all (select * from oyun.po_seyirci where oda_id = o.id and oyuncu = z.oyuncu and id > z.id order by id limit 8)) x join oyun.profiller p on p.id = x.user_id;
    return jsonb_build_object('g', jsonb_build_array(jsonb_build_object('b', 'Yazışmanın önü ve arkası', 's', l)));
  end if;
  if q.kaynak = 'suzgec' then
    select x.tur_no, x.hane into tn, hn from oyun.yo_suzgec x where x.oda_id = o.id and x.user_id = q.hedef and x.zaman <= coalesce(q.karar_at, clock_timestamp()) order by x.id desc limit 1;
    select koltuk into k from oyun.po_uye where oda_id = o.id and user_id = q.hedef limit 1;
    if k is null then select koltuk into k from oyun.po_is where oda_id = o.id and user_id = q.hedef limit 1; end if;
    select array_agg(distinct x.tur) into sz from oyun.yo_suzgec x where x.oda_id = o.id and x.user_id = q.hedef;
    select jsonb_agg(jsonb_build_object('ad', coalesce(oyun.osk_yer(o, x.tur_no, x.hane), 'yeri kayıtlı değil'), 'm', x.yazi, 'v', true, 'n', x.n) order by x.i) into l
      from (select tur_no, hane, yazi, count(*) n, min(id) i from oyun.yo_suzgec where oda_id = o.id and user_id = q.hedef group by 1, 2, 3 order by i desc limit 8) x;
    if l is not null then g := g || jsonb_build_object('b', 'Yazdığı, süzgeç durdurdu (kimse görmedi)', 's', l); end if;
  end if;
  if tn is null then return jsonb_strip_nulls(jsonb_build_object('suz', to_jsonb(sz), 'g', g)); end if;

  if o.oyun = 'isim' then
    a := coalesce(o.veri -> 'harf' ->> tn, '?');
    s := case when hn between 0 and 5 then format('%s harfiyle başlayan bir %s yaz.', a, (array['isim','şehir','hayvan','bitki','eşya','meslek'])[hn + 1]) else format('%s harfiyle başlayan isim, şehir, hayvan, bitki, eşya ve meslek yaz.', a) end;
    if k is not null then
      select jsonb_agg(jsonb_build_object('ad', v_hane[n.i + 1], 'm', case when x.metin is null then '(boş kaldı)' else x.metin end, 'v', q.koltuk is not null and n.i = hn) order by n.i) into l from generate_series(0, 5) n(i) left join oyun.po_is x on x.oda_id = o.id and x.tur = tn and x.adim = n.i and x.koltuk = k;
      if exists (select 1 from oyun.po_is x where x.oda_id = o.id and x.tur = tn and x.koltuk = k) then g := g || jsonb_build_object('b', format('%s harfinde yazdıklarının hepsi', a), 's', l); end if;
    end if;
    if hn between 0 and 5 then
      select jsonb_agg(jsonb_build_object('ad', oyun.osk_koltuk_ad(o.id, x.koltuk), 'm', x.metin) order by x.koltuk) into l from oyun.po_is x where x.oda_id = o.id and x.tur = tn and x.adim = hn and x.koltuk is distinct from k and x.metin is not null;
      if l is not null then g := g || jsonb_build_object('b', format('Öteki oyuncular %s için ne yazdı', lower(replace(v_hane[hn + 1], 'İ', 'i'))), 's', l); end if;
    end if;
  elsif o.oyun = 'ansik' then
    select m.soru, m.cevap into a, b from oyun.yo_madde m where m.id = coalesce((o.veri -> 'eski' ->> tn)::int, case when o.tur = tn then (o.veri ->> 'm')::int end);
    s := coalesce(a || ' (Boşluğa inandırıcı bir yalan uydur.)', 'Boşluğa inandırıcı bir yalan uydur.');
    select coalesce(jsonb_agg(jsonb_build_object('ad', oyun.osk_koltuk_ad(o.id, x.koltuk), 'm', x.metin, 'v', x.koltuk is not distinct from q.koltuk) order by x.koltuk), '[]') into l from oyun.po_is x where x.oda_id = o.id and x.tur = tn and x.adim = 0 and x.metin is not null;
    if b is not null then l := l || jsonb_build_object('ad', 'Doğru cevap', 'm', b); end if; if l <> '[]' then g := g || jsonb_build_object('b', 'Bu soruya yazılanlar', 's', l); end if;
  elsif o.oyun = 'kafa' then
    select max(x.metin) filter (where x.koltuk = 0), max(x.metin) filter (where x.koltuk = 1) into a, b from oyun.po_is x where x.oda_id = o.id and x.adim = 0
      and x.tur = (select max(t.tur) from (select w.tur from oyun.po_is w where w.oda_id = o.id and w.adim = 0 and w.tur < tn and w.metin is not null group by w.tur having count(*) = 2) t);
    s := case when a is null or b is null then 'Aklına gelen ilk kelimeyi yaz.' else format('“%s” ile “%s” kelimelerinin ortasındaki kelimeyi yaz.', a, b) end;
    select jsonb_agg(jsonb_build_object('ad', (x.tur + 1) || '. tur, ' || oyun.osk_koltuk_ad(o.id, x.koltuk), 'm', x.metin, 'v', q.koltuk is not null and x.tur = tn and x.koltuk = k) order by x.tur, x.koltuk) into l from oyun.po_is x where x.oda_id = o.id and x.adim = 0 and x.metin is not null and x.tur between tn - 2 and tn + 1;
    if l is not null then g := g || jsonb_build_object('b', 'Önceki ve sonraki kelimeler', 's', l); end if;
  elsif o.oyun = 'kostebek' then
    a := case when k = (o.veri ->> 'm')::int then o.veri ->> 'kos' else o.veri ->> 'ana' end;
    s := case when tn = 9 then format('Köstebek yakalandı. Ötekilerin gizli kelimesini tahmin et (doğrusu “%s”).', o.veri ->> 'ana') else format('Gizli kelimen “%s”. Kelimeyi söylemeden tek kelimelik ipucu ver.', coalesce(a, '?')) end || case when k = (o.veri ->> 'm')::int then ' Bu oyuncu köstebekti.' else '' end;
    select jsonb_agg(jsonb_build_object('ad', oyun.osk_koltuk_ad(o.id, x.koltuk) || case when x.tur = 9 then ', tahmin' else '' end, 'm', x.metin, 'v', x.tur = q.tur and x.koltuk = q.koltuk) order by x.zaman) into l from oyun.po_is x where x.oda_id = o.id and x.adim in (0, 2) and x.metin is not null;
    if l is not null then g := g || jsonb_build_object('b', 'Verilen ipuçları, sırayla', 's', l); end if;
  elsif o.oyun = 'manset' then
    select x.metin into a from oyun.po_is x where x.oda_id = o.id and x.tur = tn and x.adim = hn - 1;
    s := case when hn = 0 then 'Uydurma bir gazete manşeti yaz.' when hn % 2 = 1 then format('Şu manşeti çiz: “%s”', coalesce(a, '?')) else 'Önceki sayfadaki çizime bakıp manşetini yaz.' end;
    select jsonb_agg(jsonb_strip_nulls(jsonb_build_object('ad', (x.adim + 1) || '. sayfa, ' || oyun.osk_koltuk_ad(o.id, x.koltuk), 'm', coalesce(x.metin, 'çizim'), 'v', x.adim = hn, 'c', case when x.adim in (hn - 1, hn + 1) then nullif(x.cizim, '') end)) order by x.adim) into l from oyun.po_is x where x.oda_id = o.id and x.tur = tn;
    if l is not null then g := g || jsonb_build_object('b', format('%s. gazetenin sayfaları, sırayla', tn + 1), 's', l); end if;
  elsif o.oyun = 'tercuman' then
    select x.metin, x.ek into a, b from oyun.po_is x where x.oda_id = o.id and x.tur = tn and x.adim = 0 limit 1;
    s := case when hn = 0 then 'Lider olarak bir söz söyle.' else format('Liderin sözünü tercüme et: “%s”%s', coalesce(a, '?'), coalesce(' (' || lower(b) || ' bir sesle)', '')) end;
    select jsonb_agg(jsonb_build_object('ad', case when x.adim = 0 then 'Lider, ' else '' end || oyun.osk_koltuk_ad(o.id, x.koltuk), 'm', x.metin, 'v', x.adim = hn and x.koltuk = q.koltuk) order by x.adim, x.koltuk) into l from oyun.po_is x where x.oda_id = o.id and x.tur = tn and x.adim < 2 and x.metin is not null;
    if l is not null then g := g || jsonb_build_object('b', 'Liderin sözü ve tercümeler', 's', l); end if;
  end if;
  return jsonb_strip_nulls(jsonb_build_object('soru', s, 'suz', to_jsonb(sz), 'g', g));
end $f$;

-- Şikâyet açılınca ve karar verilince o an saklanır. Bağlam çıkarılamazsa oyuncunun hamlesi ve karar yine geçer.
create or replace function oyun.osk_an_yaz() returns trigger language plpgsql set search_path = '' as $f$
begin
  begin new.an := coalesce(oyun.osk_an(new), new.an); exception when others then raise warning 'osk_an %: %', new.id, sqlerrm; end; return new;
end $f$;
drop trigger if exists osk_an_yaz on oyun.osk; create trigger osk_an_yaz before insert or update of durum, yazi on oyun.osk for each row execute function oyun.osk_an_yaz();

-- Süzgeç: durdurulan yazının turu ve hanesi de yazılır
create or replace function oyun.yo_hata(p oyun.profiller, o oyun.po_oda, m text, p_sinir int, p_isim boolean, p_hane int) returns text language plpgsql set search_path = '' as $f$
declare t text; n int; v_tur int := case when o.asama = 'hak' then 9 else o.tur end;
begin
  if m = '' then return 'Önce bir şey yaz.'; end if; if char_length(m) > p_sinir then return format('En fazla %s harf yazabilirsin.', p_sinir); end if;
  t := oyun.yo_suz(m, p_isim); if t is null then return null; end if;
  insert into oyun.yo_suzgec(user_id, oyun, oda_id, yazi, tur, zaman, tur_no, hane) values (p.id, o.oyun, o.id, m, t, clock_timestamp(), v_tur, p_hane);
  select count(*) into n from oyun.yo_suzgec where oda_id = o.id and user_id = p.id;
  if n % 3 = 0 then
    insert into oyun.osk(anahtar, kaynak, oda_id, oyun, hedef, yazi, yer, baglam, ilk) values ('sz:' || o.id || ':' || p.id, 'suzgec', o.id, o.oyun, p.id, m, 'Oda ' || o.id || ', ' || oyun.osk_yer(o, v_tur, p_hane) || ', süzgeç ' || n || ' kez durdurdu',
      (select jsonb_agg(jsonb_build_object('ad', coalesce(nullif(btrim(p.ad_soyad), ''), p.kad), 'm', q.yazi, 'v', true) order by q.id) from (select * from oyun.yo_suzgec where oda_id = o.id and user_id = p.id order by id desc limit 6) q), clock_timestamp())
    on conflict (anahtar) where durum = 'acik' do update set yazi = excluded.yazi, yer = excluded.yer, baglam = excluded.baglam;
  end if;
  return oyun.yo_suz_mesaj(t);
end $f$;
create or replace function oyun.yo_hata(p oyun.profiller, o oyun.po_oda, m text, p_sinir int, p_isim boolean) returns text language sql set search_path = '' as $f$ select oyun.yo_hata(p, o, m, p_sinir, p_isim, null::int) $f$;

-- İsim Şehir hangi hanede durdurulduğunu bildirsin (yeniden çalışınca bir şey değişmez, aranan yer yoksa durur)
do $y$
declare r record; d text; n int; f regprocedure := 'public.yo_gonder(bigint,integer,integer,text,integer,text[],boolean)'::regprocedure;
begin
  for r in select * from (values
    ('else oyun.yo_hata(p, o, m, 24, true) end;', 'else oyun.yo_hata(p, o, m, 24, true, g - 1) end;'),
    ('then h := oyun.yo_hata(p, o, m, 24, false); end if;', 'then h := oyun.yo_hata(p, o, m, 24, false, g - 1); end if;')) t(eski, yeni) loop
    d := pg_get_functiondef(f); continue when position(r.yeni in d) > 0; n := (length(d) - length(replace(d, r.eski, ''))) / length(r.eski);
    if n <> 1 then raise exception 'yo_gonder içinde aranan yer % kez bulundu: %', n, r.eski; end if; execute replace(d, r.eski, r.yeni);
  end loop;
end $y$;

create or replace function public.mod_salon_liste(p_sekme text default 'acik') returns jsonb language plpgsql stable security definer set search_path = '' as $f$
declare p oyun.profiller := oyun.osk_gorevli(); t timestamptz := clock_timestamp();
begin
  if p_sekme = 'suzgec' then return coalesce((select jsonb_agg(jsonb_build_object('kim', oyun.kht_kisi(q.user_id), 'oyun', oyun.po_ad(q.oyun), 'yazi', q.yazi, 'tur', q.tur, 'zaman', q.zaman, 'yer', (select oyun.osk_yer(o, q.tur_no, q.hane) from oyun.po_oda o where o.id = q.oda_id)) order by q.id desc) from (select * from oyun.yo_suzgec s where s.zaman > t - interval '7 days' and oyun.osk_gorunur(p, s.user_id) order by s.id desc limit 80) q), '[]'); end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', q.id, 'kaynak', q.kaynak, 'oda', q.oda_id, 'oyun', oyun.po_ad(q.oyun), 'kim', oyun.kht_kisi(q.hedef), 'yazi', q.yazi, 'cizim', q.cizim, 'yer', q.yer, 'baglam', q.baglam, 'an', q.an, 'ilk', q.ilk, 'say', q.say, 'nedenler', q.nd, 'notlar', q.nt, 'karar', q.karar, 'karar_ad', q.karar_ad, 'karar_at', q.karar_at, 'veren', case when q.veren is not null then oyun.mod_kod(q.veren) end, 'geri', q.durum = 'karar' and (coalesce(p.yonetici, false) or oyun.bas_mod(p.id) or q.veren = p.id),
      'gecmis', jsonb_build_object('sikayet', (select count(*) from oyun.osk g where g.hedef = q.hedef and g.id <> q.id and g.ilk > t - interval '30 days'), 'ceza', (select count(*) from oyun.osk g where g.hedef = q.hedef and g.id <> q.id and g.karar_at > t - interval '30 days' and g.karar <> 'sorunyok')), 'susturma', (select susturma_bitis from oyun.profiller where id = q.hedef and susturma_bitis > oyun.simdi()))
      order by case when p_sekme = 'karar' then -extract(epoch from q.karar_at) else case when 'tehdit' = any(q.nd) then 0 else 1 end end, q.say desc, q.ilk)
    from (select s.id, s.kaynak, s.oda_id, s.oyun, s.hedef, s.yazi, s.cizim, s.yer, s.baglam, s.ilk, s.durum, s.karar, s.karar_ad, s.karar_at, s.veren, case when s.durum = 'acik' then coalesce(oyun.osk_an(s), s.an) else s.an end an, k.say, k.nd, k.nt
           from (select * from oyun.osk w where w.durum = case when p_sekme = 'karar' then 'karar' else 'acik' end and oyun.osk_gorunur(p, w.hedef) order by case when p_sekme = 'karar' then w.karar_at end desc, w.ilk limit 60) s
           left join lateral (select count(*) say, coalesce(array_agg(distinct x.neden), '{}') nd, coalesce(jsonb_agg(x.aciklama order by x.zaman) filter (where x.aciklama is not null), '[]') nt from oyun.osk_kisi x where x.osk_id = s.id) k on true) q), '[]');
end $f$;
revoke all on function oyun.osk_yer(oyun.po_oda, int, int), oyun.osk_koltuk_ad(bigint, int), oyun.osk_an(oyun.osk), oyun.osk_an_yaz(), oyun.yo_hata(oyun.profiller, oyun.po_oda, text, int, boolean, int), oyun.yo_hata(oyun.profiller, oyun.po_oda, text, int, boolean) from public, anon, authenticated;
revoke all on function public.mod_salon_liste(text) from public, anon; grant execute on function public.mod_salon_liste(text) to authenticated;
