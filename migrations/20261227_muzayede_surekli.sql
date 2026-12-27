-- 27.12.2026 · Müzayede hiç boş kalmasın (Ercan: "Müzayede boşmuş arttır burayı boş olmasın kalıcı olarak")
-- Sebep: katalogda toplam 131 eser vardı, 20.12'de hepsi satıldı; havuz boşalınca yeni lot açılamıyordu.
-- Çözüm: "81 İl Koleksiyonu". Basılmamış çeşit azalınca sıradaki ilin 10 eseri kendiliğinden kataloğa girer; 81 il bitince yeni cilt başlar.
create table if not exists oyun.muzayede_il_seri (
  il_id smallint not null references oyun.iller(id), cilt integer not null check (cilt >= 1),
  zaman timestamptz not null default now(), primary key (il_id, cilt));
alter table oyun.muzayede_il_seri enable row level security;
revoke all on oyun.muzayede_il_seri from public, anon, authenticated;
create index if not exists muzayede_lot_eser_idx on oyun.muzayede_lotlar(eser_id, kapanis desc);
create index if not exists muzayede_katalog_seri_idx on oyun.muzayede_katalog(seri);

-- Sıradaki ilin koleksiyonunu kataloğa ekler; çok oyunculu illerin önce gelme ihtimali yüksektir
create or replace function oyun.mz_il_seri_ac() returns text
 language plpgsql security definer set search_path to '' as $function$
declare v_cilt integer; i record; ek text; s text; h integer; y integer; renkler text[] := array['#c62828','#1565c0','#2e7d32','#6a1b9a','#c9a227','#8d6e63','#00838f','#ad1457']; r text; r2 text;
begin
  perform pg_advisory_xact_lock(91407, 2);
  select coalesce(max(cilt), 1) into v_cilt from oyun.muzayede_il_seri;
  if (select count(*) from oyun.muzayede_il_seri where cilt = v_cilt) >= (select count(*) from oyun.iller) then v_cilt := v_cilt + 1; end if;
  select il.id, il.ad into i from oyun.iller il
   where not exists (select 1 from oyun.muzayede_il_seri x where x.il_id = il.id and x.cilt = v_cilt)
   order by -ln(1 - random()) / (5 + (select count(*) from oyun.profiller p where p.il_id = il.id and not p.yasakli and p.son_gorulme > oyun.simdi() - interval '7 days')) limit 1;
  if i.id is null then return null; end if;
  insert into oyun.muzayede_il_seri(il_id, cilt) values (i.id, v_cilt);
  ek := 'il' || i.id || '_' || v_cilt || '_'; s := i.ad || ' Koleksiyonu' || case when v_cilt > 1 then ' ' || v_cilt || '. cilt' else '' end;
  h := abs(hashtext(ek) % 1000); y := 1925 + h % 20; r := renkler[1 + h % 8]; r2 := renkler[1 + (h + 3) % 8];
  insert into oyun.muzayede_katalog(kod, ad, kategori, seri, nadirlik, taban, adet, motif, renk, donem, aciklama) values
   (ek||'pul',     format('%s Hatıra Pulu, %s', i.ad, y), 'pul', s, 'siradan', 4000 + h % 8 * 100, 4, 'pul', r, y::text, format('%s için basılmış damgasız hatıra pulu; renkleri canlı.', i.ad)),
   (ek||'afis',    format('%s Seçim Afişi, %s', i.ad, 1950 + h % 6 * 4), 'belge', s, 'siradan', 4300 + h % 7 * 100, 4, 'afis', r2, (1950 + h % 6 * 4)::text, format('%s sokaklarına asılmış taş baskı seçim afişi.', i.ad)),
   (ek||'madalyon',format('%s Hatıra Madalyonu', i.ad), 'sikke', s, 'siradan', 4600 + h % 6 * 100, 4, 'sikke', '#b08d57', '1930''lar', format('Üzerinde %s adı yazılı bronz hatıra madalyonu.', i.ad)),
   (ek||'kilim',   format('%s Kilimi', i.ad), 'hali', s, 'siradan', 4800 + h % 9 * 100, 4, 'hali', r, '20. yüzyıl başı', format('%s yöresinden kök boyalı, el dokuması kilim.', i.ad)),
   (ek||'tablo',   format('%s Pazarında Bir Esnaf', i.ad), 'tablo', s, 'nadir', 18000 + h % 9 * 1000, 3, 'tablo_portre', r2, '1930''lar', format('%s çarşısından bir esnafın yağlı boya portresi.', i.ad)),
   (ek||'defter',  format('%s Belediye Meclisi Tutanak Defteri', i.ad), 'belge', s, 'nadir', 19000 + h % 8 * 1000, 3, 'defter', '#5d4037', y::text, format('%s belediye meclisinin el yazması tutanakları.', i.ad)),
   (ek||'saat',    format('%s Hükümet Konağı Saati', i.ad), 'saat', s, 'nadir', 20000 + h % 9 * 1000, 3, 'saat', '#c9a227', '1890''lar', format('%s hükümet konağının duvarından inmiş, hâlâ çalışan pirinç saat.', i.ad)),
   (ek||'araba',   format('%s Plakalı %s Model Klasik', lpad(i.id::text, 2, '0'), 1955 + h % 18), 'otomobil', s, 'cok_nadir', 70000 + h % 9 * 3000, 2, 'araba', r, (1955 + h % 18)::text, format('İlk sahibinden %s plakalı, elden geçirilmiş klasik otomobil.', i.ad)),
   (ek||'gerdan',  format('%s Eşrafından Altın Gerdanlık', i.ad), 'mucevher', s, 'cok_nadir', 68000 + h % 8 * 3000, 2, 'mucevher', '#d4af37', '19. yüzyıl', format('%s yöresinin köklü bir ailesinden kalma altın gerdanlık.', i.ad)),
   (ek||'berat',   format('%s Fahri Hemşehrilik Beratı', i.ad), 'belge', 'Şehir Beratları' || case when v_cilt > 1 then ' ' || v_cilt || '. cilt' else '' end, 'efsanevi', 300000 + h % 7 * 10000, 1, 'mazbata', '#b71c1c', y::text, format('%s adına düzenlenmiş mühürlü ve yaldızlı berat. Tek nüsha.', i.ad))
  on conflict (kod) do nothing;
  return s;
end $function$;
revoke all on function oyun.mz_il_seri_ac() from public, anon, authenticated;

-- Salonu dolu tutar: çeşit azalınca yeni il açılır; seçilen nadirlikte eser yoksa başka nadirliğe geçilir. Aynı eserden salonda aynı anda tek nüsha.
create or replace function oyun.mz_sistem_lot_ac(p_adet integer default null) returns integer
 language plpgsql security definer set search_path to '' as $function$
declare
  a oyun.muzayede_ayar; v_t timestamptz := oyun.simdi(); v_eksik integer; v_acilan integer := 0;
  v_nad text; v_eser bigint; v_saat numeric; r double precision; v_deneme integer; v_ac integer := 0;
begin
  if not oyun.uzaktan_modul_acik('muzayede') then return 0; end if;
  perform pg_advisory_xact_lock(91407, 1);
  select * into a from oyun.muzayede_ayar where id = 1 for update;
  v_eksik := coalesce(p_adet, a.acik_lot_hedef - (select count(*) from oyun.muzayede_lotlar where durum = 'acik' and satici is null));
  if v_eksik <= 0 then return 0; end if;
  while v_ac < 12 and exists (
    select 1 from (values ('siradan', 32), ('nadir', 24), ('cok_nadir', 16), ('efsanevi', 1)) g(n, en_az)
     where (select count(*) from oyun.muzayede_katalog k where k.nadirlik = g.n
              and (select count(*) from oyun.muzayede_eserler e where e.katalog = k.kod) < k.adet) < g.en_az) loop
    perform oyun.mz_il_seri_ac(); v_ac := v_ac + 1;
  end loop;
  while v_eksik > 0 loop
    v_eser := null; v_deneme := 0;
    while v_eser is null and v_deneme < 8 loop
      v_deneme := v_deneme + 1;
      r := random();
      v_nad := case when r < 0.05 then 'efsanevi' when r < 0.22 then 'cok_nadir' when r < 0.55 then 'nadir' else 'siradan' end;
      if v_nad = 'efsanevi' and (exists (select 1 from oyun.muzayede_lotlar l join oyun.muzayede_eserler e on e.id = l.eser_id
             join oyun.muzayede_katalog k on k.kod = e.katalog where l.durum = 'acik' and k.nadirlik = 'efsanevi')
           or (a.son_efsanevi is not null and a.son_efsanevi > v_t - interval '72 hours')) then
        v_nad := 'cok_nadir';
      end if;
      select e.id into v_eser from oyun.muzayede_eserler e join oyun.muzayede_katalog k on k.kod = e.katalog
       where e.durum = 'havuz' and e.sahip is null and k.nadirlik = v_nad
         and not exists (select 1 from oyun.muzayede_lotlar l where l.eser_id = e.id and (l.durum = 'acik' or l.kapanis > v_t - interval '12 hours'))
         and not exists (select 1 from oyun.muzayede_eserler e2 where e2.katalog = e.katalog and e2.durum = 'artirmada')
       order by random() limit 1;
      if v_eser is null then
        select oyun.mz_eser_bas(x.kod) into v_eser from (
          select k.kod from oyun.muzayede_katalog k
           where k.nadirlik = v_nad and (select count(*) from oyun.muzayede_eserler e where e.katalog = k.kod) < k.adet
             and not exists (select 1 from oyun.muzayede_eserler e2 where e2.katalog = k.kod and e2.durum = 'artirmada')
           order by random() limit 1) x;
      end if;
    end loop;
    exit when v_eser is null;
    v_saat := case v_nad when 'efsanevi' then 48 when 'cok_nadir' then 24 + random() * 12 when 'nadir' then 20 + random() * 8 else 14 + random() * 8 end;
    insert into oyun.muzayede_lotlar(eser_id, satici, baslangic, bitis, ilk_bitis)
      values (v_eser, null, greatest(500, oyun.mz_yuvarla(oyun.mz_deger(v_eser) * a.baslangic_oran)),
              date_trunc('minute', v_t + make_interval(secs => v_saat * 3600)), date_trunc('minute', v_t + make_interval(secs => v_saat * 3600)));
    update oyun.muzayede_eserler set durum = 'artirmada' where id = v_eser;
    if v_nad = 'efsanevi' then update oyun.muzayede_ayar set son_efsanevi = v_t where id = 1; a.son_efsanevi := v_t; end if;
    v_acilan := v_acilan + 1; v_eksik := v_eksik - 1;
  end loop;
  return v_acilan;
end $function$;

-- Katalog büyüdü: sıralamadaki "tam set" sayımı yalnız oyuncunun eseri olan serilere bakar
do $y$
declare d text; eski text := '(select count(distinct k2.seri) from oyun.muzayede_katalog k2 where oyun.mz_set_tam(pr.id, k2.seri))';
begin
  d := pg_get_functiondef('public.muzayede_siralama()'::regprocedure);
  if position(eski in d) > 0 then
    execute replace(d, eski, '(select count(*) from (select distinct k3.seri from oyun.muzayede_eserler e3 join oyun.muzayede_katalog k3 on k3.kod = e3.katalog where e3.sahip = pr.id and e3.durum in (''kasa'',''sergide'',''artirmada'')) k2 where oyun.mz_set_tam(pr.id, k2.seri))');
  elsif position('k3.seri' in d) = 0 then raise exception 'muzayede_siralama beklenen hâlde değil'; end if;
end $y$;

update oyun.muzayede_ayar set acik_lot_hedef = 15 where id = 1 and acik_lot_hedef < 15;
