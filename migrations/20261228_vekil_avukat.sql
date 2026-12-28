-- 28.12.2026 · VEKİL AVUKATLIK YAPAMAZ (Ercan: "Bunu bir sonraki genel seçimden itibaren oyuna koy vekil olan yapamasın.
--   Genel seçimden 5 gün önce duyuru gelsin … telefona bildirim gitmesin")
-- Dayanak: Avukatlık Kanunu m.43 — "Milletvekilleri, milletvekilliği süresince avukatlık yapamazlar."
-- Kural, bir sonraki GENEL seçimin göreve başlama anında açılır (tarih seçim takvimini izler; erken seçim olursa öne gelir).
-- Yeni dava hemen kapanır; eldeki dosyalar için 72 saat devir süresi vardır. Ruhsat, baro kaydı ve büro korunur.
-- Oyuncu verisi değişmez; yalnız yeni sütun, yeni tablo, yeni zamanlayıcı adımı ve işlev gövdeleri.

alter table oyun.hukuk_ayar add column if not exists vekil_avukat_yasak boolean not null default true;
alter table oyun.hukuk_ayar add column if not exists vekil_avukat_karar_at timestamptz not null default now();
alter table oyun.hukuk_ayar add column if not exists vekil_avukat_secim bigint;
alter table oyun.hukuk_ayar add column if not exists vekil_avukat_bas timestamptz;
alter table oyun.hukuk_ayar add column if not exists vekil_avukat_kesin boolean not null default false;
alter table oyun.hukuk_ayar add column if not exists vekil_avukat_devir_saat integer not null default 72;
alter table oyun.hukuk_ayar add column if not exists vekil_avukat_duyuru_gun integer not null default 5;
alter table oyun.hukuk_ayar add column if not exists vekil_avukat_duyuru_at timestamptz;

create table if not exists oyun.vekil_avukat_devir (
  makam_id bigint primary key,
  user_id uuid not null,
  bas timestamptz not null,
  bitis timestamptz not null,
  kapandi timestamptz,
  kapanan_dosya integer
);
alter table oyun.vekil_avukat_devir enable row level security;
revoke all on oyun.vekil_avukat_devir from public, anon, authenticated;

-- Kişi, kural başladıktan sonra göreve gelmiş bir milletvekili mi? Değilse null.
create or replace function oyun.vekil_avukat_engel(u uuid)
 returns text language sql stable set search_path to ''
as $function$
 select 'Milletvekilleri görev süresince avukatlık yapamaz (Avukatlık Kanunu m.43). Ruhsatın, baro kaydın ve büron korunur; vekilliğin bitince mesleğe dönebilirsin.'::text
 where exists (select 1 from oyun.makamlar m join oyun.hukuk_ayar a on a.id = 1
   where m.user_id = u and m.tur = 'mv' and m.bit is null and a.vekil_avukat_yasak
     and a.vekil_avukat_bas is not null and oyun.simdi() >= a.vekil_avukat_bas and m.bas >= a.vekil_avukat_bas)
$function$;

create or replace function oyun.avukat_gorev_engeli(u uuid)
 returns text language sql stable set search_path to ''
as $function$
 select case
  when u is null then null
  when exists(select 1 from oyun.mahkeme_uye m where m.user_id=u)
   then 'Yüksek Mahkeme üyeleri görev süresince avukatlık yapamaz (Anayasa m.140: hâkimler kanunda belirtilenler dışında resmî ve özel hiçbir görev alamaz). Üyeliğin bitince mesleğe dönebilirsin.'
  when exists(select 1 from oyun.makamlar m where m.user_id=u and m.tur='cb' and m.bit is null)
   then 'Cumhurbaşkanı görev süresince avukatlık yapamaz (Avukatlık Kanunu m.11: aylık veya ödenek alınan kamu görevi avukatlıkla birleşmez). Görevin bitince mesleğe dönebilirsin.'
  when oyun.vali_aktif(u)
   then 'Valiler görev süresince avukatlık yapamaz (Avukatlık Kanunu m.11: aylık alınan kamu görevi avukatlıkla birleşmez). Ruhsatın ve baro kaydın korunur; valiliğin bitince mesleğe dönebilirsin.'
  when oyun.elci_aktif(u)
   then 'Büyükelçiler görev süresince avukatlık yapamaz (Avukatlık Kanunu m.11: aylık alınan kamu görevi avukatlıkla birleşmez). Ruhsatın ve baro kaydın korunur; büyükelçiliğin bitince mesleğe dönebilirsin.'
  else oyun.vekil_avukat_engel(u) /* VEKIL_AVUKAT */
 end
$function$;

-- ELDEKİ dosyada iş yapma engeli: yeni vekile 72 saatlik devir süresi tanır. Yeni dava alma bunu KULLANMAZ.
create or replace function oyun.avukat_dosya_engel(u uuid)
 returns text language sql stable set search_path to ''
as $function$
 select case
  when oyun.avukat_gorev_engeli(u) is not null and oyun.avukat_gorev_engeli(u) = oyun.vekil_avukat_engel(u)
   and exists (select 1 from oyun.makamlar m join oyun.hukuk_ayar a on a.id = 1
     where m.user_id = u and m.tur = 'mv' and m.bit is null
       and oyun.simdi() < m.bas + make_interval(hours => a.vekil_avukat_devir_saat))
  then case
   when not oyun.avukat_ruhsatli(u) then 'Avukatlık ruhsatın aktif değil.'
   when not oyun.baro_uyesi(u) then 'Mesleği icra etmek için Türkiye Barosu levhasına kayıtlı olmalısın (Adliye > Türkiye Barosu).'
   when oyun.avukat_yasak_bitis(u) is not null then 'Baro disiplin kararıyla '||to_char(oyun.avukat_yasak_bitis(u) at time zone 'Europe/Istanbul','DD.MM.YYYY HH24:MI')||' tarihine kadar işten yasaklısın.'
  end
  else oyun.avukat_engel(u) end
$function$;

-- Var olan işlevlerde tek satırlık değişiklikler (gövdenin geri kalanı canlıdakiyle aynı kalır)
do $do$
declare r record; g text; y text;
begin
  for r in select * from (values
    ('public.avukat_savunma_ver(bigint,text)',
     $a$if not oyun.avukat_mi(p.id) then raise exception 'Yalniz ruhsatli avukat hukuki savunma sunabilir.'; end if;$a$,
     $b$if oyun.avukat_dosya_engel(p.id) is not null then raise exception '%', oyun.avukat_dosya_engel(p.id); end if; /* VEKIL_AVUKAT */$b$),
    ('public.avukat_istinaf(bigint,text)',
     $a$engel:=oyun.avukat_engel(p.id);$a$,
     $b$engel:=oyun.avukat_dosya_engel(p.id); /* VEKIL_AVUKAT */$b$),
    ('oyun.bakanlik_avukat_bitir(bigint,text)',
     $a$format('%s kadrolu avukatlığın sona erdi: %s. Serbest avukatlığa dönebilirsin.', coalesce(ad, b.bakanlik), p_neden)$a$,
     $b$format('%s kadrolu avukatlığın sona erdi: %s%s', coalesce(ad, b.bakanlik), rtrim(p_neden, '. '), case when oyun.avukat_gorev_engeli(b.avukat_id) is null /* VEKIL_AVUKAT */ then '. Serbest avukatlığa dönebilirsin.' else '.' end)$b$)
  ) v(fn, eski, yeni) loop
    g := pg_get_functiondef(r.fn::regprocedure);
    if position('VEKIL_AVUKAT' in g) > 0 then continue; end if;
    y := replace(g, r.eski, r.yeni);
    if y = g then raise exception 'VEKIL_AVUKAT: % içinde beklenen satır yok', r.fn; end if;
    execute y;
  end loop;
end $do$;

create or replace function oyun.vekil_avukat_tick()
 returns integer language plpgsql set search_path to ''
as $function$
declare a oyun.hukuk_ayar; s oyun.secimler; t timestamptz := oyun.simdi(); r record; h record; v record; gun date; n int := 0; k int; bitis_m text;
begin
  select * into a from oyun.hukuk_ayar where id = 1 for update;
  if not a.vekil_avukat_yasak then return 0; end if;

  -- 1) Hedef seçim: karardan sonraki ilk genel seçim (olağan ya da erken; ara seçim sayılmaz). Göreve başlayınca sabitlenir.
  if not a.vekil_avukat_kesin then
    select x.* into s from oyun.secimler x
     where x.tur = 'mv' and coalesce(x.sonuc->>'iptal', '') = '' and (not coalesce(x.ara, false) or x.ara_neden = 'erken_secim')
       and x.oy_bas > a.vekil_avukat_karar_at and x.goreve_bas is not null
     order by x.oy_bas limit 1;
    if s.id is null then return 0; end if;
    if a.vekil_avukat_secim is distinct from s.id or a.vekil_avukat_bas is distinct from s.goreve_bas
       or (s.durum = 'tamam' and t >= s.goreve_bas) then
      update oyun.hukuk_ayar set vekil_avukat_secim = s.id, vekil_avukat_bas = s.goreve_bas,
        vekil_avukat_kesin = (s.durum = 'tamam' and t >= s.goreve_bas) where id = 1;
      a.vekil_avukat_bas := s.goreve_bas;
    end if;

    -- 2) Duyuru: seçimden 5 gün önce 10.00. unvan 'Oyun Yönetimi · Duyuru' olduğu için telefona bildirim GİTMEZ (tg_yayin_push).
    gun := (s.oy_bas at time zone 'Europe/Istanbul')::date;
    if a.vekil_avukat_duyuru_at is null and t < s.goreve_bas and t >= oyun.tr_an(gun - a.vekil_avukat_duyuru_gun, 10) then
      insert into oyun.yayinlar(tur, gonderen, metin, zaman, unvan)
      values ('sistem', '5a9ffa76-18d0-494a-8b1d-3a1d03dd4378', oyun.vekil_avukat_duyuru_metni(gun, a.vekil_avukat_devir_saat), t, 'Oyun Yönetimi · Duyuru');
      perform oyun.olay('duyuru', format('Oyun Yönetimi: ⚖️ %s genel seçimiyle göreve başlayan milletvekilleri, vekillikleri süresince avukatlık yapamayacak.', to_char(gun, 'DD.MM.YYYY')), null, null, t);
      update oyun.hukuk_ayar set vekil_avukat_duyuru_at = t where id = 1;
      n := n + 1;
    end if;
  end if;
  if t < a.vekil_avukat_bas then return n; end if;

  -- 3) Göreve yeni başlayan vekil avukatlar: yeni iş kapanır, eldeki dosyalara devir süresi verilir
  for r in select m.id, m.user_id, m.bas, m.bas + make_interval(hours => a.vekil_avukat_devir_saat) bitis
     from oyun.makamlar m join oyun.avukat_ruhsat ar on ar.user_id = m.user_id and ar.durum = 'aktif'
     where m.tur = 'mv' and m.bit is null and m.bas >= a.vekil_avukat_bas
       and not exists (select 1 from oyun.vekil_avukat_devir d where d.makam_id = m.id) loop
    begin
      insert into oyun.vekil_avukat_devir(makam_id, user_id, bas, bitis) values (r.id, r.user_id, r.bas, r.bitis);
      bitis_m := to_char(r.bitis at time zone 'Europe/Istanbul', 'DD.MM.YYYY HH24:MI');
      update oyun.avukat_teklifleri set durum = 'iptal' where avukat_id = r.user_id and durum = 'bekliyor';
      update oyun.hukuk_is_teklifleri set durum = 'iptal' where avukat_id = r.user_id and durum = 'bekliyor';
      for h in select * from oyun.hukuk_isleri where avukat_id = r.user_id and durum = 'vekil_atandi' for update loop
        if h.emanet > 0 then perform oyun.para_islem(h.muvekkil, h.emanet, 'adliye', 'Hukuki iş #' || h.id || ' emanet iadesi (avukat milletvekili oldu)', t); end if;
        update oyun.hukuk_isleri set durum = 'avukat_bekliyor', avukat_id = null, ucret = 0, prim = 0, emanet = 0, atama_at = null where id = h.id;
        perform oyun.bildir(h.muvekkil, format('Hukuki iş #%s avukatın Av. %s milletvekili olduğu için işi yürütemiyor; ücretin iade edildi, yeni avukat arayabilirsin.', h.id, oyun.kad(r.user_id)), t);
      end loop;
      k := 0;
      for v in select x.dava_id, x.muvekkil from oyun.avukat_vekaletleri x join oyun.adliye_davalar d on d.id = x.dava_id
         where x.avukat_id = r.user_id and x.aktif and coalesce(x.kaynak, '') <> 'bakanlik' and (d.durum = 'acik' or (d.durum = 'karar' and not d.kesin)) loop
        k := k + 1;
        if t < r.bitis then
          perform oyun.bildir(v.muvekkil, format('Dava #%s: vekilin Av. %s milletvekili oldu ve dosyana en geç %s tarihine kadar bakabilir. Beklemeden vekâleti bitirip yeni avukat tutabilirsin. Dosya o güne kadar sürerse vekâlet kendiliğinden biter, sürelerin uzatılır ve Baro''dan avukat isteyebilirsin.', v.dava_id, oyun.kad(r.user_id), bitis_m), t);
        end if;
      end loop;
      perform oyun.bildir(r.user_id, 'Milletvekili olduğun için görevin süresince avukatlık yapamazsın; yeni dava alamazsın. Ruhsatın, baro kaydın ve büron korunur, vekilliğin bitince mesleğe dönersin.'
        || case when k > 0 and t < r.bitis then format(' Elindeki %s dosyada %s tarihine kadar savunma verebilir, istinafa başvurabilir ya da vekâletten çekilebilirsin.', k, bitis_m) else '' end, t);
      n := n + 1;
    exception when others then perform oyun.tick_hata_yaz('vekil_avukat_basla', sqlerrm, r.user_id::text);
    end;
  end loop;

  -- 4) Devir süresi dolanlar: kalan vekâletler süre korunarak kapanır
  for r in select d.*, exists (select 1 from oyun.makamlar m where m.id = d.makam_id and m.bit is null) gorevde
     from oyun.vekil_avukat_devir d where d.kapandi is null and d.bitis <= t loop
    begin
      k := 0;
      if r.gorevde then
        k := oyun.avukat_vekalet_kapat(r.user_id, 'avukat milletvekili oldu');
        if k > 0 then perform oyun.bildir(r.user_id, format('Milletvekilliğin nedeniyle verilen devir süresi doldu; kalan %s vekâletin sona erdi, müvekkillerine süre uzatımı verildi.', k), t); end if;
      end if;
      update oyun.vekil_avukat_devir set kapandi = t, kapanan_dosya = k where makam_id = r.makam_id;
      n := n + 1;
    exception when others then perform oyun.tick_hata_yaz('vekil_avukat_kapat', sqlerrm, r.user_id::text);
    end;
  end loop;
  return n;
end $function$;

create or replace function oyun.vekil_avukat_duyuru_metni(p_gun date, p_saat integer)
 returns text language sql immutable set search_path to ''
as $function$
 select format(E'⚖️ Milletvekilleri artık avukatlık yapamayacak\n\n%s genel seçimiyle göreve başlayan milletvekilleri, vekillikleri süresince avukatlık yapamaz. Gerçek hayatta da kural böyle (Avukatlık Kanunu m.43).\n\n• Seçilen avukatlar yeni dava alamaz.\n• Ellerindeki dosyalara göreve başladıktan sonra %s saat daha bakabilirler. Süre bitince kalan vekâletler sona erer, müvekkillerin süreleri uzatılır.\n• Ruhsat, baro kaydı ve hukuk bürosu silinmez. Vekillik bitince mesleğe dönülür.\n• Milletvekili olmayan parti genel başkanları avukatlığa devam edebilir.\n\nAvukatın aday olduysa davan için şimdiden plan yapmanı öneririz. Avukatsız kalırsan Baro''dan avukat isteyebilirsin.',
   to_char(p_gun, 'DD.MM.YYYY'), p_saat)
$function$;

revoke all on function oyun.vekil_avukat_engel(uuid) from public, anon, authenticated;
revoke all on function oyun.avukat_dosya_engel(uuid) from public, anon, authenticated;
revoke all on function oyun.vekil_avukat_tick() from public, anon, authenticated;
revoke all on function oyun.vekil_avukat_duyuru_metni(date, integer) from public, anon, authenticated;
grant execute on function oyun.vekil_avukat_engel(uuid) to service_role;
grant execute on function oyun.avukat_dosya_engel(uuid) to service_role;
grant execute on function oyun.vekil_avukat_tick() to service_role;
grant execute on function oyun.vekil_avukat_duyuru_metni(date, integer) to service_role;

insert into oyun.zamanlayici_adim(adim, komut, periyot_dk, ofset_dk, sira, aktif)
values ('vekil_avukat', 'select oyun.vekil_avukat_tick()', 5, 1, 54, true)
on conflict (adim) do update set komut = excluded.komut, periyot_dk = excluded.periyot_dk, ofset_dk = excluded.ofset_dk, sira = excluded.sira;
